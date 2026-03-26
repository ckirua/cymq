UV := uv
PYTHON := python
TEST_DIR := tests
.DEFAULT_GOAL := help

.PHONY: build_ext clean help install reqs run sdist sync test wheel

help:
	@echo "temp Makefile commands:"
	@echo "  build_ext  - Build Cython extensions in place"
	@echo "  clean      - Clean build and dist"
	@echo "  install    - Install package editable (no-build-isolation)"
	@echo "  reqs       - Print Python requirements"
	@echo "  run        - Run a Python module via \$$M"
	@echo "  sdist      - Build source distribution"
	@echo "  sync       - uv: create venv and install deps (incl. dev)"
	@echo "  test       - Run unit tests"
	@echo "  wheel      - Build wheel"
	@echo "  help       - Show this help"

build_ext:
	@$(UV) run $(PYTHON) setup.py build_ext --inplace

clean:
	@rm -rf build/
	@rm -rf dist/
	@rm -rf *.egg-info/
	@find . -type f -name "*.so" -delete
	@find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true

install:
	@$(UV) pip install -e . --no-build-isolation

reqs:
	@$(UV) pip install -r requirements.txt

run:
	@$(UV) run --no-sync -m $(M)

sdist:
	@$(UV) build --sdist --out-dir dist

sync:
	@$(UV) sync --extra dev --editable

test:
	@$(UV) run $(PYTHON) -m pytest $(TEST_DIR)/ -v

wheel:
	@$(UV) build --wheel --out-dir dist
