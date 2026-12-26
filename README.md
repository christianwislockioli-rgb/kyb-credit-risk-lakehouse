# Motor de Risco de Crédito PJ & Detecção de Contágio Societário (KYB)

![Arquitetura Executiva](docs/imagens/arquitetura_executiva.png)

> **Aviso:** O score cadastral e fiscal deste projeto é um índice experimental, baseado apenas em dados públicos abertos para estudo e portfólio. Não é bureau de crédito e não substitui análise formal de compliance ou concessão.

---

## 1. Problema de negócio e decisão

Bancos, cooperativas, fintechs e operações B2B costumam aprovar crédito ou contratos para empresas sem restrição direta, mas com sinais que só aparecem cruzando bases:

1. **Risco fiscal oculto:** capital social baixo e dívidas altas na Dívida Ativa da União (PGFN).
2. **Contágio societário ("empresa laranja"):** CNPJ novo e limpo na ponta, mas ligado a sócio que participa de empresa sancionada (CEIS/CNEP) ou muito endividada na União.
3. **Risco macro e setorial:** combinação de CNAE, UF e porte em que o ativo problemático subiu no SCR.data do Banco Central.

O pipeline automatiza ingestão, saneamento, LGPD, modelagem dimensional (SCD Tipo 2 e bridge N:N) e um app web (recorte Santa Catarina) para consultar um CNPJ e ver de onde veio o score.

---

## 2. Fontes oficiais (públicas e gratuitas)

| Fonte | Formato | Frequência | Uso no projeto |
| :--- | :--- | :--- | :--- |
| **Receita Federal (CNPJ + QSA)** | CSV/ZIP (`ISO-8859-1`) | Mensal | Capital social, porte, abertura, CNAE, situação cadastral e sócios |
| **PGFN (Dívida Ativa)** | CSV/ZIP | Trimestral | Dívidas previdenciária, não previdenciária e FGTS por CNPJ |
| **Portal da Transparência (CGU)** | CSV / API REST | Diária | CEIS e CNEP |
| **Banco Central (SCR.data + SGS)** | CSV + API REST JSON | Mensal / Diária | Carteira ativa e inadimplência PJ por UF/CNAE/porte; Selic e juros PJ |

---

## 3. Arquitetura, papéis e latência

### Lakehouse
Databricks com **Unity Catalog** em camadas: `00_landing` (Volumes/Data Lake) → `01_bronze` (Delta bruto + `_rescued_data`) → `02_silver` (deduplicação, contratos ODCS, Deletion Vectors, CDF, LGPD) → `03_gold` (star schema, bridge N:N e SCD2 via `dbt-databricks`), além de `98_ops` (telemetria) e `99_quarantine` (dead-letter e circuit breaker).

### Divisão de trabalho
- **Data Engineering:** extratores (`httpx`/Polars), `00_landing`, Auto Loader em `01_bronze`, saneamento/contratos/quarentena/LGPD em `02_silver` e `99_quarantine`, Liquid Clustering, DABs, CI/CD e `98_ops`.
- **Analytics Engineering:** modelagem Kimball em `03_gold` (`dbt-databricks`), SCD Tipo 2 com point-in-time join, `brg_empresa_socio`, testes, regras do score e dicionário.
- **Platform / CloudOps (ADR 001):** Terraform, VPC/Private Link, NCC, SCIM e bindings de catálogo no ambiente corporativo.

### Latência
| Padrão | Status | Observação |
| :--- | :--- | :--- |
| **Batch agendado** | Ativo (ingestão) | Receita, PGFN e SCR saem em ciclos mensais, trimestrais ou diários. |
| **Micro-batch (`availableNow=True`)** | Ativo (Bronze) | Consome o backlog da landing e encerra o Serverless ao terminar. |
| **Streaming contínuo** | Não se aplica | Não há evento em tempo real nas fontes públicas. |
| **Online serving (ms)** | Em ADR | Hoje o app lê `03_gold` via SQL Warehouse; em produção com SLA abaixo de 50 ms, vale olhar Online Tables. |
| **Reverse ETL** | Em ADR | Devolução idempotente de scores para motor de crédito ou CRM, se necessário. |

### Diagramas e decisões
O diagrama em Mermaid está em [`docs/arquitetura.mmd`](docs/arquitetura.mmd); premissas, trade-offs e volumetria ficam em [`docs/adr/001-arquitetura-lakehouse.md`](docs/adr/001-arquitetura-lakehouse.md).

---

## 4. Status e entregas

O acompanhamento de fases, issues e marcos fica no GitHub Projects do repositório.