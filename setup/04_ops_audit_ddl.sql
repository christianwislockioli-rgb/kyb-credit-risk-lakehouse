-- setup/04_ops_audit_ddl.sql
-- Tabela central de telemetria e auditoria operacional (DEV e PROD)

CREATE TABLE IF NOT EXISTS workspace.dev_98_ops.pipeline_audit_log (
    run_id STRING NOT NULL COMMENT 'ID da execução no Databricks Jobs ou execução local',
    batch_id STRING NOT NULL COMMENT 'Identificador único do lote processado',
    pipeline_name STRING NOT NULL COMMENT 'Nome lógico do pipeline',
    layer STRING NOT NULL COMMENT 'Camada Medallion (bronze, silver, gold, reconciliation)',
    target_table STRING NOT NULL COMMENT 'Tabela Unity Catalog alvo',
    watermark_start TIMESTAMP COMMENT 'Início da janela processada (UTC)',
    watermark_end TIMESTAMP COMMENT 'Fim da janela processada (UTC)',
    qt_rows_read BIGINT NOT NULL COMMENT 'Total de registros lidos da origem',
    qt_rows_written BIGINT NOT NULL COMMENT 'Total de registros gravados na tabela alvo',
    qt_rows_quarantine BIGINT NOT NULL COMMENT 'Total de registros desviados para 99_quarantine',
    vl_duration_sec DECIMAL(12, 2) NOT NULL COMMENT 'Tempo de execução em segundos',
    status STRING NOT NULL COMMENT 'SUCCESS, FAILED ou CIRCUIT_BREAKER_TRIPPED',
    error_message STRING COMMENT 'Mensagem resumida em caso de falha',
    ts_logged_at TIMESTAMP NOT NULL COMMENT 'Timestamp UTC do registro de auditoria'
)
USING DELTA
COMMENT 'DEV: Registro operacional de execuções, volumes, watermarks e SLAs dos pipelines'
    TBLPROPERTIES (
        domain = 'credito_pj_kyb',
        owner_group = 'grp_engenharia_dados',
        data_classification = 'internal'
    );

CREATE TABLE IF NOT EXISTS workspace.prod_98_ops.pipeline_audit_log (
    run_id STRING NOT NULL COMMENT 'ID da execução no Databricks Jobs ou execução local',
    batch_id STRING NOT NULL COMMENT 'Identificador único do lote processado',
    pipeline_name STRING NOT NULL COMMENT 'Nome lógico do pipeline',
    layer STRING NOT NULL COMMENT 'Camada Medallion (bronze, silver, gold, reconciliation)',
    target_table STRING NOT NULL COMMENT 'Tabela Unity Catalog alvo',
    watermark_start TIMESTAMP COMMENT 'Início da janela processada (UTC)',
    watermark_end TIMESTAMP COMMENT 'Fim da janela processada (UTC)',
    qt_rows_read BIGINT NOT NULL COMMENT 'Total de registros lidos da origem',
    qt_rows_written BIGINT NOT NULL COMMENT 'Total de registros gravados na tabela alvo',
    qt_rows_quarantine BIGINT NOT NULL COMMENT 'Total de registros desviados para 99_quarantine',
    vl_duration_sec DECIMAL(12, 2) NOT NULL COMMENT 'Tempo de execução em segundos',
    status STRING NOT NULL COMMENT 'SUCCESS, FAILED ou CIRCUIT_BREAKER_TRIPPED',
    error_message STRING COMMENT 'Mensagem resumida em caso de falha',
    ts_logged_at TIMESTAMP NOT NULL COMMENT 'Timestamp UTC do registro de auditoria'
)
USING DELTA
COMMENT 'PROD: Registro operacional de execuções, volumes, watermarks e SLAs dos pipelines'
    TBLPROPERTIES (
        domain = 'credito_pj_kyb',
        owner_group = 'grp_engenharia_dados',
        data_classification = 'internal'
    );
