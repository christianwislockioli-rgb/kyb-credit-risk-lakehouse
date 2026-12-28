"""Configuração centralizada 12-Factor via Pydantic Settings."""

from __future__ import annotations

from functools import lru_cache
from typing import Literal

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Parâmetros de ambiente do Lakehouse KYB (zero hardcoding)."""

    model_config = SettingsConfigDict(
        env_prefix="KYB_",
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    env: Literal["dev", "staging", "prod"] = Field(
        default="dev",
        description="Ambiente de execução (dev, staging ou prod).",
    )
    catalog: str = Field(
        default="workspace",
        description="Catálogo Unity Catalog alvo (no Free Edition, padrão: workspace).",
    )
    use_schema_prefix: bool = Field(
        default=True,
        description=(
            "True no Free Edition (isola dev_01_bronze vs prod_01_bronze no mesmo catálogo). "
            "False em Enterprise com catálogos separados por ambiente."
        ),
    )
    uf_filter: str = Field(
        default="SC",
        min_length=2,
        max_length=2,
        description="UF alvo do recorte geográfico.",
    )
    max_quarantine_ratio: float = Field(
        default=0.05,
        ge=0.0,
        le=1.0,
        description=(
            "Limiar máximo de registros desviados para quarentena antes do Circuit Breaker."
        ),
    )
    min_expected_rows: int = Field(
        default=1,
        ge=1,
        description="Volume mínimo esperado por lote para evitar ingestão silenciosa vazia.",
    )
    secret_scope: str = Field(
        default="dev_kyb_secrets",
        description="Nome do Databricks Secret Scope para leitura segura em runtime.",
    )
    log_level: Literal["DEBUG", "INFO", "WARNING", "ERROR"] = Field(
        default="INFO",
        description="Nível de logging estruturado.",
    )

    def _resolve_schema(self, base_schema: str) -> str:
        if self.use_schema_prefix:
            return f"{self.env}_{base_schema}"
        return base_schema

    @property
    def schema_landing(self) -> str:
        return self._resolve_schema("00_landing")

    @property
    def schema_bronze(self) -> str:
        return self._resolve_schema("01_bronze")

    @property
    def schema_silver(self) -> str:
        return self._resolve_schema("02_silver")

    @property
    def schema_gold(self) -> str:
        return self._resolve_schema("03_gold")

    @property
    def schema_ops(self) -> str:
        return self._resolve_schema("98_ops")

    @property
    def schema_quarantine(self) -> str:
        return self._resolve_schema("99_quarantine")

    @property
    def volume_raw_files(self) -> str:
        return f"/Volumes/{self.catalog}/{self.schema_landing}/raw_files"

    @property
    def volume_checkpoints(self) -> str:
        return f"/Volumes/{self.catalog}/{self.schema_landing}/checkpoints"

    @property
    def volume_ci_artifacts(self) -> str:
        return f"/Volumes/{self.catalog}/{self.schema_landing}/ci_artifacts"

    @property
    def audit_log_table(self) -> str:
        return f"{self.catalog}.{self.schema_ops}.pipeline_audit_log"

    def table_fqn(
        self,
        layer: Literal["bronze", "silver", "gold", "ops", "quarantine"],
        table_name: str,
    ) -> str:
        """Retorna o nome completo de 3 níveis (catalog.schema.table) no Unity Catalog."""
        schema_map = {
            "bronze": self.schema_bronze,
            "silver": self.schema_silver,
            "gold": self.schema_gold,
            "ops": self.schema_ops,
            "quarantine": self.schema_quarantine,
        }
        return f"{self.catalog}.{schema_map[layer]}.{table_name}"


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Retorna instância cacheada de Settings."""
    return Settings()
