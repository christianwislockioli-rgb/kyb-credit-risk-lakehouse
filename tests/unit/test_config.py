"""Testes unitários da configuração 12-Factor."""

from __future__ import annotations

import pytest

from kyb_credit_risk.config import Settings


def test_default_settings_free_edition_isolation() -> None:
    settings = Settings()
    assert settings.env == "dev"
    assert settings.catalog == "workspace"
    assert settings.schema_bronze == "dev_01_bronze"
    assert settings.schema_quarantine == "dev_99_quarantine"
    assert settings.volume_raw_files == "/Volumes/workspace/dev_00_landing/raw_files"
    assert settings.audit_log_table == "workspace.dev_98_ops.pipeline_audit_log"


def test_settings_prod_env_override(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("KYB_ENV", "prod")
    monkeypatch.setenv("KYB_CATALOG", "prod_kyb")
    monkeypatch.setenv("KYB_USE_SCHEMA_PREFIX", "false")

    settings = Settings()
    assert settings.schema_gold == "03_gold"
    assert settings.table_fqn("gold", "fct_risco_credito_pj") == (
        "prod_kyb.03_gold.fct_risco_credito_pj"
    )
