-- setup/01_unity_catalog_ddl.sql
-- DDL idempotente de fundação do Unity Catalog (Databricks Free Edition)
-- Isolamento de ambientes via prefixo de schema (dev_* vs prod_*) no catálogo padrão `workspace`.
-- Em ambiente Enterprise (pago), substituir por catálogos isolados (dev_kyb, stg_kyb, prod_kyb)
-- com Managed Storage Location dedicada e:
--   ALTER CATALOG prod_kyb ENABLE PREDICTIVE OPTIMIZATION;

USE CATALOG workspace;

-- ============================================================================
-- AMBIENTE DEV (dev_*)
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS workspace.dev_00_landing
COMMENT 'DEV: Volumes para arquivos brutos, checkpoints versionados e artefatos CI';

CREATE SCHEMA IF NOT EXISTS workspace.dev_01_bronze
COMMENT 'DEV: Dados brutos imutáveis em Delta Lake com metadados de auditoria';

CREATE SCHEMA IF NOT EXISTS workspace.dev_02_silver
COMMENT 'DEV: Dados saneados, tipados, deduplicados e conformes a contratos ODCS';

CREATE SCHEMA IF NOT EXISTS workspace.dev_03_gold
COMMENT 'DEV: Produtos de dados analíticos KYB (Star Schema, Bridge N:N e SCD2)';

CREATE SCHEMA IF NOT EXISTS workspace.dev_98_ops
COMMENT 'DEV: Telemetria operacional de execuções, watermarks e reconciliação';

CREATE SCHEMA IF NOT EXISTS workspace.dev_99_quarantine
COMMENT 'DEV: Dead-letter de registros inválidos com diagnóstico completo';

CREATE VOLUME IF NOT EXISTS workspace.dev_00_landing.raw_files
COMMENT 'DEV: Pouso temporário de arquivos brutos (Receita, PGFN, CGU, BCB) antes da Bronze';

CREATE VOLUME IF NOT EXISTS workspace.dev_00_landing.checkpoints
COMMENT 'DEV: Checkpoints versionados e schemaLocation do Auto Loader';

CREATE VOLUME IF NOT EXISTS workspace.dev_00_landing.ci_artifacts
COMMENT 'DEV: Armazenamento de artefatos CI (manifest.json do dbt para Slim CI)';

-- ============================================================================
-- AMBIENTE PROD (prod_*)
-- ============================================================================
CREATE SCHEMA IF NOT EXISTS workspace.prod_00_landing
COMMENT 'PROD: Volumes para arquivos brutos, checkpoints versionados e artefatos CI';

CREATE SCHEMA IF NOT EXISTS workspace.prod_01_bronze
COMMENT 'PROD: Dados brutos imutáveis em Delta Lake com metadados de auditoria';

CREATE SCHEMA IF NOT EXISTS workspace.prod_02_silver
COMMENT 'PROD: Dados saneados, tipados, deduplicados e conformes a contratos ODCS';

CREATE SCHEMA IF NOT EXISTS workspace.prod_03_gold
COMMENT 'PROD: Produtos de dados analíticos KYB (Star Schema, Bridge N:N e SCD2)';

CREATE SCHEMA IF NOT EXISTS workspace.prod_98_ops
COMMENT 'PROD: Telemetria operacional de execuções, watermarks e reconciliação';

CREATE SCHEMA IF NOT EXISTS workspace.prod_99_quarantine
COMMENT 'PROD: Dead-letter de registros inválidos com diagnóstico completo';

CREATE VOLUME IF NOT EXISTS workspace.prod_00_landing.raw_files
COMMENT 'PROD: Pouso temporário de arquivos brutos (Receita, PGFN, CGU, BCB) antes da Bronze';

CREATE VOLUME IF NOT EXISTS workspace.prod_00_landing.checkpoints
COMMENT 'PROD: Checkpoints versionados e schemaLocation do Auto Loader';

CREATE VOLUME IF NOT EXISTS workspace.prod_00_landing.ci_artifacts
COMMENT 'PROD: Armazenamento de artefatos CI (manifest.json do dbt para Slim CI)';
