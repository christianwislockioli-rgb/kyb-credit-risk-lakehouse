# ADR 001 — Arquitetura Lakehouse KYB, Dimensionamento e Fronteira Free vs. Enterprise

- **Status:** Aceito
- **Data:** 2026-12-25
- **Domínio:** Inteligência de Crédito PJ & Prevenção a Fraudes (KYB)

---

## 1. Contexto

Bancos, cooperativas e operações B2B perdem dinheiro ao aprovar crédito ou homologar fornecedores com cadastro limpo, mas com sinais espalhados em bases públicas mal estruturadas:

1. **Receita Federal (CNPJ + QSA):** CSV/ZIP mensais em `ISO-8859-1` sem cabeçalho, com cadastro e quadro societário.
2. **PGFN (Dívida Ativa):** CSV/ZIP trimestrais (previdenciária, não previdenciária e FGTS) com moeda em formato BR.
3. **Portal da Transparência — CGU (CEIS/CNEP):** CSV diário e API REST com sanções.
4. **Banco Central (SCR.data + SGS):** CSV mensal de carteira ativa e ativo problemático por UF/CNAE/porte, além de Selic e taxas PJ via API.

O objetivo é entregar um pipeline auditável no **Databricks Free Edition (custo R$ 0)** com carga incremental, histórico real (SCD Tipo 2), detecção de contágio societário (N:N) e um app web de consulta por CNPJ.

---

## 2. Decisão

Adotar **Data Lakehouse (Medallion)** no Databricks com **Unity Catalog**, separação lógica de ambientes, extração externa desacoplada e modelagem Kimball em `dbt-databricks`.

### 2.1. Camadas e isolamento no Free Edition
Como o Free Edition tem 1 workspace e 1 metastore (sem Account Console ou Workspace-Catalog Binding), os ambientes usam **prefixo de schema** no catálogo gerenciado, via Pydantic Settings em `config.py`:

- `<env>_00_landing`: Managed Volumes (`/Volumes/<catalog>/<env>_00_landing/raw_files`, `checkpoints`, `ci_artifacts`).
- `<env>_01_bronze`: tabelas Delta imutáveis (`raw_*`) via Auto Loader (`cloudFiles`, `availableNow=True`, `schemaEvolutionMode='rescue'`).
- `<env>_02_silver`: tabelas saneadas (`clean_*`) com tipagem explícita (`DECIMAL(18,4)` + `cd_moeda='BRL'`, `DATE`, `TIMESTAMP` UTC), Deletion Vectors, CDF, Column Mapping (`name`) e `targetFileSize = 128 MB`.
- `<env>_03_gold`: star schema e bridge (`dim_*`, `fct_*`, `brg_*`) via `dbt-databricks`, `targetFileSize = 256 MB` e Liquid Clustering (`CLUSTER BY`).
- `<env>_98_ops`: telemetria (`pipeline_audit_log`).
- `<env>_99_quarantine`: dead-letter (`qtn_*`) com circuit breaker (teto de 5% de rejeição por lote).

### 2.2. Recorte e ingestão (custo zero)
- **Recorte:** **Santa Catarina (`UF = 'SC'`)**, cerca de 1,1M a 1,5M de estabelecimentos/CNPJs (ativos e inativos), QSA e dívidas PGFN correspondentes; CEIS/CNEP integral; SCR.data + SGS no recorte SC/BR.
- **Competências:** 2 a 3 competências mensais consecutivas da Receita para provar carga incremental, mudanças cadastrais e **SCD Tipo 2**.
- **Extração:** por conta das restrições de egress e da ausência de Lakeflow Connect CDC no Free Edition, extratores em Python (`httpx`, `tenacity`, `Pydantic`, filtragem em streaming/Polars por UF antes do upload) rodam no **GitHub Actions** ou localmente e enviam arquivos compactados aos Volumes via SDK/CLI.

### 2.3. Grão das tabelas Gold
| Tabela Gold | Tipo | Grão |
| :--- | :--- | :--- |
| `dim_empresa_scd2` | SCD Tipo 2 | 1 linha por versão de `cnpj_basico` em `[ts_valid_from_utc, ts_valid_to_utc)` + membro dummy (`empresa_sk = -1`) |
| `brg_empresa_socio` | Bridge N:N | 1 linha por vínculo entre `empresa_sk` e `socio_sk` com `vl_fator_peso` (soma `1.0` por empresa) e flags de contágio |
| `dim_cnae_risco_bcb` | Dimensão setorial | 1 linha por `(dt_competencia, sg_uf, cd_cnae_secao, ds_porte)` com taxa de ativo problemático/inadimplência do SCR.data |
| `dim_calendario` | Dimensão tempo | 1 linha por `dt_referencia` (`America/Sao_Paulo`) |
| `fct_risco_credito_pj` | Periodic snapshot | 1 linha por `(empresa_sk, dt_competencia)` com capital social, dívida PGFN (`DECIMAL(18,4)`), alavancagem, contágio, benchmark BCB e `vl_score_risco` (0–100) |

### 2.4. Estimativas (volume, SLA, RPO/RTO e retenção)
- **Volume bruto mensal (SC):**
  - Receita (empresas, estabelecimentos SC e sócios ligados): ~1,8 a 3,0 GB por competência.
  - PGFN (SC): ~300 a 600 MB por trimestre.
  - CGU + BCB: ~150 a 300 MB por competência.
  - **Total bruto (3 competências):** ~6 a 11 GB na `00_landing`.
- **No Lakehouse (Delta + Zstd, ~4x–5x):** ~1,5 a 3,0 GB somando Bronze, Silver e Gold (dentro do limite do Free Edition e Serverless 2X-Small).
- **Arquivos por lote:** abaixo de 50 por competência → **Directory Listing** no Auto Loader basta (File Notification via SQS/Event Grid só faz sentido em centenas de milhares de arquivos).
- **SLA, RPO e RTO:**
  - **SLA:** mensal (Receita/SCR) e diário/semanal (CGU/SGS); teto de 60 min por run (`RUN_DURATION_SECONDS > 3600` alerta).
  - **RPO:** 24h para CGU/SGS; 1 competência mensal para Receita/SCR.
  - **RTO:** abaixo de 30 min via `RESTORE TABLE` e `databricks jobs repair-run`.
- **Retenção Delta:** `logRetentionDuration = interval 30 days` e `deletedFileRetentionDuration = interval 7 days` (`VACUUM RETAIN 168 HOURS`).

### 2.5. PII e LGPD
- Mesmo com CPF parcialmente mascarado na Receita, **nome completo de sócio PF** + **CPF parcial** são PII.
- Classificar colunas de sócios PF (`nm_socio`, `nr_cpf_cnpj_socio`) com tags no Unity Catalog, aplicar **Column Masking** em Silver/Gold e usar só dados sintéticos em `tests/fixtures/`.

---

## 3. Alternativas descartadas

1. **Brasil inteiro (~60M+ CNPJs) no Free Edition:** risco de estouro de tempo/memória no Warehouse 2X-Small e runners do GitHub Actions; o filtro `uf_filter` em `config.py` já permite escalar depois sem mexer no core.
2. **Postgres/Supabase no meio do caminho:** gargalo de I/O e custo de escrita OLTP para arquivos em GB; o upload vai direto para Volumes em `00_landing`.
3. **Notebooks soltos na UI ou Pandas puro:** dificulta `pytest`, code review, `.whl` e CI/CD.
4. **`PARTITIONED BY` + `ZORDER BY` manual:** substituído por Liquid Clustering (`CLUSTER BY`) para reduzir small files e facilitar evolução de chaves.
5. **`FLOAT`/`DOUBLE` para capital e dívida:** risco de arredondamento em alavancagem e reconciliação.

---

## 4. Consequências e trade-offs

### Ganhos
- Reprocessamento determinístico (Bronze imutável, Silver idempotente, Gold via dbt).
- Rastreio de falhas em `99_quarantine` e execuções em `98_ops.pipeline_audit_log`.
- Score explicável por regras (sem modelo opaco).

### Free Edition vs. Enterprise

| Capacidade | Free Edition (este repo) | Enterprise (evolução) |
| :--- | :--- | :--- |
| **Ambientes** | Prefixo de schema (`dev_*`, `prod_*`) | Workspaces separados, buckets dedicados, bindings via Terraform (`infra/`) |
| **Identidade e rede** | GitHub Secrets + CLI/SDK no Actions | Dual Service Principals, OIDC, SCIM, Private Link, NCC |
| **LGPD** | `SET MASK` via SQL nas colunas PII | ABAC por Governed Tags + Entra ID SSO no BI |
| **Compute e tuning** | `CLUSTER BY`, `OPTIMIZE`/`VACUUM` agendados, 1 Warehouse 2X-Small | `CLUSTER BY AUTO`, Predictive Optimization, 3 Warehouses isolados |
| **Observabilidade** | `98_ops.pipeline_audit_log`, `EXCEPT`, Query Profile manual | System Tables (`billing.usage`, `query.history`, `lakeflow`, `access.audit`) |