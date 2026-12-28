## Contexto e Objetivo
- **Card/Issue:** #
- **Resumo técnico da mudança:**

## Checklist de Engenharia de Dados (DoD)

### 1. Código, Configuração 12-Factor, Supply Chain e CI
- [ ] Lógica de transformação isolada em funções puras dentro de `src/` empacotáveis em `.whl` (não presa em notebook).
- [ ] Zero caminhos, catálogos ou limiares hardcoded (centralizados em `config.py` via Pydantic Settings).
- [ ] `uv.lock` atualizado; `ruff`, `sqlfluff`, `mypy`, `bandit`, `pip-audit` e `detect-secrets`/`gitleaks` aprovados (zero segredos hardcoded).
- [ ] Testes unitários offline (`pytest` / `assertDataFrameEqual`) e testes de contrato ODCS YAML passando.
- [ ] `databricks bundle validate` e `dbt Slim CI` (ou `dbt parse`) aprovados sem erros críticos.

### 2. Confiabilidade, Idempotência e Qualidade
- [ ] Pipeline 100% idempotente (reexecução não duplica: `MERGE INTO` com Soft/Hard Delete, `REPLACE WHERE`/`INSERT OVERWRITE`, Auto Loader checkpoint versionado ou `txnAppId`/`txnVersion` em `foreachBatch`).
- [ ] Tipagem explícita (zero `inferSchema=True` na Silver; `schemaHints` + encoding/CSV validados na Bronze; `VARIANT` para JSON dinâmico; valores em `DECIMAL(18,4)` + `cd_moeda`; timestamps em UTC + `dt_referencia`).
- [ ] Registros inválidos e `_rescued_data` desviados para `99_quarantine` com motivo auditável, telemetria em `98_ops.pipeline_audit_log` e **Circuit Breaker** ativo.
- [ ] Joins validados contra *fan-out* / *chasm traps*; relacionamentos N:N resolvidos com Bridge Table (`brg_*`); joins com dimensões SCD2 feitos em *Point-in-Time*; fatos órfãos mapeados para Membro Dummy (`-1`).

### 3. Governança, LGPD e Contratos Gold
- [ ] Tabelas criadas como **Unity Catalog Managed Tables** com `COMMENT` (incluindo grão), PK/FK `RELY` e `TBLPROPERTIES` obrigatórias (validado no `information_schema`).
- [ ] Colunas PII classificadas com tags e mascaradas (ABAC / Column Masking / Row Filter); zero exposição de PII real em `dev` (não usar `SHALLOW CLONE` sem proteção LGPD); consumo BI configurado com SSO Passthrough.
- [ ] `docs/dicionario_dados.md` atualizado. Caso haja Breaking Change na Gold, protocolo *Expand-and-Contract* respeitado e commit marcado com `!` / `BREAKING CHANGE:`.

### 4. Performance, FinOps e Operação Day 2
- [ ] Liquid Clustering (`CLUSTER BY` / `CLUSTER BY AUTO` sem `PARTITIONED BY`), `targetFileSize`, Deletion Vectors e CDF verificados; Query Profile sem fallback inesperado do Photon.
- [ ] `schedule` com `pause_status: PAUSED` em `dev`/`staging`, retries, timeouts, `max_concurrent_runs: 1`, `health`, `permissions` e `webhook_notifications` configurados no DABs.
- [ ] `docs/RUNBOOK.md` (com `RESTORE TABLE`, backfill, reset de checkpoint e matriz SEV1-4), `docs/adr/` e `CHANGELOG.md` atualizados (quando aplicável).
