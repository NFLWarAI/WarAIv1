.PHONY: install lint format test ingest backtest clean

install:
	pip install -e ".[dev]"

lint:
	ruff check src tests

format:
	ruff format src tests

test:
	pytest

ingest:
	@echo "TODO: python -m nflvalue.ingestion.nflverse"

backtest:
	@echo "TODO: python -m nflvalue.evaluation.run"

clean:
	find . -type d -name __pycache__ -exec rm -rf {} +
