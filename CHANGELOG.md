# Changelog

Todas as mudanças notáveis neste projeto são documentadas neste arquivo, seguindo [Semantic Versioning](https://semver.org/) e [Conventional Commits](https://www.conventionalcommits.org/).

## [0.2.0] - 2026-12-26
### Added
- Estrutura oficial de pacote Python instalável (`.whl`) em `src/kyb_credit_risk/` com `uv.lock`.
- Configuração 12-Factor via Pydantic Settings (`config.py`) e logging JSON (`structlog`).
- Esteira local de qualidade e Supply Chain Security (`ruff`, `sqlfluff`, `mypy`, `bandit`, `pip-audit`, `detect-secrets`, `pre-commit` e `Makefile`).
- Template oficial de Code Review & DoD (`.github/PULL_REQUEST_TEMPLATE.md`).
- Scripts SQL idempotentes de fundação do Unity Catalog (`setup/01_unity_catalog_ddl.sql` e `setup/04_ops_audit_ddl.sql`) criando schemas `00..99`, Volumes e `98_ops.pipeline_audit_log` para `dev` e `prod`.
- Adicionado o arquivo .sqlfluffignore excluindo setup/01_unity_catalog_ddl.sql, devido a uma limitação do analisador (parser) do SQLFluff 3.1.1 em relação ao DDL `CREATE VOLUME` do Databricks; a verificação de estilo (linting) permanece ativa para os demais scripts SQL.

## [0.1.0] - 2026-12-26
### Added
- Concepção de negócio, fronteiras de papel e Matriz de Latência no `README.md`.
- Diagramas universais (Mermaid em `docs/arquitetura.mmd` e visual Excalidraw em `docs/imagens/arquitetura_executiva.png`).
- `docs/adr/001-arquitetura-lakehouse.md` com dimensionamento, grão, PII e fronteira Free Edition vs. Enterprise.
- Quadro Kanban no GitHub Projects com Épicos 1 a 8.
