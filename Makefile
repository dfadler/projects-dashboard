# Entry points for this repo's checks. CI calls these exact targets, so a
# green `make check` locally means the same thing a green PR does.
#
# Requires: shellcheck, shfmt, bats-core — `brew install shellcheck shfmt bats-core`
#
# The Python side (the session-status receiver) needs a virtualenv. Every
# target that shells out to ruff/mypy/pytest depends on `venv` and always
# runs through .venv's pinned interpreter (never whatever `python3` happens
# to resolve to on PATH).

SHELL := /usr/bin/env bash

SH_FIND := find . -maxdepth 1 -type f -name '*.sh' -print0

# Python sources: the session-status receiver plus its test.
PY_SOURCES := session-status-hook-receiver/receiver.py \
              tests/test_session_status_receiver.py

# The non-test entries of PY_SOURCES, reduced to their containing
# directories, is what `coverage-py` points pytest-cov at — see
# agent-config's Makefile (where this repo's history came from) for the
# fuller rationale on why this is directory-based rather than file-based.
PY_COVERAGE_DIRS := $(sort $(dir $(filter-out tests/%,$(PY_SOURCES))))

VENV := .venv
VENV_BIN := $(VENV)/bin
VENV_STAMP := $(VENV)/.installed
PY := $(VENV_BIN)/python

# Python's own coverage floor — a MEASURED baseline, not an aspiration: 87 is
# the first honest measurement (87.63%) on this repo's own tests, rounded
# DOWN, taken by running `make coverage-py` locally (macOS, Python 3.12.2)
# with pytest==9.0.3, pytest-cov==7.1.0 pinned in requirements-dev.txt.
# Re-measure after a real change and update deliberately; don't guess a new
# number. Lowering this line takes a deliberate commit; raising it as
# coverage improves is welcome.
COVERAGE_PY_DIR := coverage-py
COVERAGE_PY_MIN := 87
COVERAGE_PY_JSON := $(COVERAGE_PY_DIR)/py-coverage.json

.PHONY: help check lint lint-sh lint-py fmt fmt-py test test-sh test-py \
        typecheck venv coverage-py

help: ## Show available targets
	@grep -E '^[a-z-]+:.*?## ' $(MAKEFILE_LIST) | awk -F':.*?## ' '{printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

check: lint typecheck test coverage-py ## Everything CI runs

venv: $(VENV_STAMP) ## Create/refresh .venv from requirements-dev.txt

$(VENV_STAMP): requirements-dev.txt
	@python3 -m venv $(VENV)
	@$(VENV_BIN)/pip install -q --upgrade pip
	@$(VENV_BIN)/pip install -q -r requirements-dev.txt
	@touch $(VENV_STAMP)
	@echo "✓ $(VENV) ready"

lint: lint-sh lint-py ## Lint shell and Python

lint-sh: ## shellcheck + shfmt (check only)
	@$(SH_FIND) | xargs -0 shellcheck
	@$(SH_FIND) | xargs -0 shfmt -i 2 -ci -d

lint-py: venv ## ruff check + ruff format --check
	@$(PY) -m ruff check $(PY_SOURCES)
	@$(PY) -m ruff format --check $(PY_SOURCES)

typecheck: venv ## mypy --strict over the Python sources
	@$(PY) -m mypy --strict --ignore-missing-imports $(PY_SOURCES)

fmt: fmt-py ## Rewrite sources to the repo's style
	@$(SH_FIND) | xargs -0 shfmt -i 2 -ci -w

fmt-py: venv ## Rewrite Python to ruff's style
	@$(PY) -m ruff check --fix $(PY_SOURCES)
	@$(PY) -m ruff format $(PY_SOURCES)

test: test-sh test-py ## Run every suite

test-sh: ## Run the bats suites
	@bats tests

test-py: venv ## Run the pytest suite
	@$(PY) -m pytest tests -q

# Re-runs the pytest suite under pytest-cov and enforces COVERAGE_PY_MIN
# above. CI calls this exact target, so the local and CI numbers come from
# the same command.
coverage-py: venv ## Measure pytest coverage and enforce the floor
	@rm -rf $(COVERAGE_PY_DIR)
	@mkdir -p $(COVERAGE_PY_DIR)
	@$(PY) -m pytest tests -q \
	  $(addprefix --cov=,$(PY_COVERAGE_DIRS)) \
	  --cov-report=term-missing \
	  --cov-report=json:$(COVERAGE_PY_JSON)
	@bash check-python-coverage.sh $(COVERAGE_PY_JSON) $(COVERAGE_PY_MIN)
