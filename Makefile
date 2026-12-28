.PHONY: sync lint format test audit build hooks

sync:
	uv sync

lint:
	uv run ruff check src tests
	uv run ruff format --check src tests
	uv run mypy src
	uv run sqlfluff lint setup

format:
	uv run ruff check --fix src tests
	uv run ruff format src tests

test:
	uv run pytest tests/unit

audit:
	uv run bandit -c pyproject.toml -r src
	uv run pip-audit

build:
	uv build --wheel

hooks:
	uv run pre-commit install
