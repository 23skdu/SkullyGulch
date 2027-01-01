# Skully Gulch - Godot 4.7.2 Project Makefile
# Verification, testing, asset validation, and release automation.

SHELL := /bin/bash

GODOT        ?= $(shell command -v godot 2>/dev/null || command -v godot4 2>/dev/null || echo godot)
PYTHON       ?= $(shell if [ -x venv/bin/python3 ]; then echo venv/bin/python3; else command -v python3 2>/dev/null || echo python3; fi)
CURL         ?= $(shell command -v curl 2>/dev/null || echo curl)
UNZIP        ?= $(shell command -v unzip 2>/dev/null || echo unzip)
GDLINT       ?= $(shell command -v gdlint 2>/dev/null || true)
GDFORMAT     ?= $(shell command -v gdformat 2>/dev/null || true)
MARKDOWNLINT ?= $(shell command -v markdownlint 2>/dev/null || true)
SOCAT        ?= $(shell command -v socat 2>/dev/null || true)
GH           ?= $(shell command -v gh 2>/dev/null || true)

GODOT_VERSION ?= 4.7.2
GUT_VERSION   ?= 9.7.1
GUT_URL       ?= https://github.com/bitwes/Gut/archive/refs/tags/v$(GUT_VERSION).zip
TEMPLATES_URL ?= https://github.com/godotengine/godot/releases/download/$(GODOT_VERSION)-stable/Godot_v$(GODOT_VERSION)-stable_export_templates.tpz
COI_SW_SHA    ?= 7b1d2a092d0d2dd2b7270b6f12f13605de26f214
COI_SW_SHA256 ?= e97bbac6017322d48aa54a5bc7ce473c725a4b7376ff245002e0ba71c3dcdd7e
COI_SW_URL    ?= https://raw.githubusercontent.com/gzuidhof/coi-serviceworker/$(COI_SW_SHA)/coi-serviceworker.js
GIT_SHA       ?= $(shell git rev-parse --short HEAD 2>/dev/null || echo unknown)
RELEASE_VERSION ?= $(shell grep -m1 '^config/version=' project.godot | cut -d'"' -f2)

UNAME_S := $(shell uname -s)
ifeq ($(UNAME_S),Darwin)
EXPORT_TEMPLATES_DIR ?= $(HOME)/Library/Application Support/Godot/export_templates/$(GODOT_VERSION).stable
else
DATA_HOME := $(if $(XDG_DATA_HOME),$(XDG_DATA_HOME),$(HOME)/.local/share)
EXPORT_TEMPLATES_DIR ?= $(DATA_HOME)/godot/export_templates/$(GODOT_VERSION).stable
endif

BUILD_DIR     ?= build
WEB_DIR       ?= $(BUILD_DIR)/web
LINUX_DIR     ?= $(BUILD_DIR)/linux
WINDOWS_DIR   ?= $(BUILD_DIR)/windows
MACOS_DIR     ?= $(BUILD_DIR)/macos

PYTHON_SCRIPTS := scripts/check_assets.py scripts/check_coverage.py scripts/check_deadcode.py scripts/check_web_export.py scripts/generate_sprites.py scripts/generate_audio.py scripts/generate_ui_atlas.py scripts/generate_skully_sheet.py scripts/generate_snake_sheets.py scripts/generate_macaroni_sheet.py tests/python/test_verification_scripts.py tests/python/test_generate_sprites.py tests/python/test_generate_audio.py tests/python/test_check_web_export.py tests/python/test_generate_ui_atlas.py tests/python/test_generate_skully_sheet.py tests/python/test_generate_snake_sheets.py tests/python/test_generate_macaroni_sheet.py

.PHONY: all help ci ci-local check check-godot check-tools deps deps-python sprites sprites-force install-gut templates install-templates \
	build-info prep-build import run editor godot-lsp lsp test test-unit test-integration test-python \
	lint lint-gd lint-python lint-docs fmt fmt-check check-assets check-coverage check-orphans \
	deadcode build build-web build-linux build-windows build-macos build-all smoke-web serve-web clean clean-all

all: check

## help: Print available targets and descriptions
help:
	@echo "Skully Gulch (Godot $(GODOT_VERSION)) - Makefile Targets"
	@echo ""
	@echo "Setup & Dependencies:"
	@echo "  check-godot       Verify Godot 4.7.2 is installed"
	@echo "  check-tools       Check local CI/CD and Godot dev tools"
	@echo "  deps              Install GUT ($(GUT_VERSION)) if missing"
	@echo "  install-gut       Force (re)install GUT into addons/gut/"
	@echo "  deps-python       Install Python tooling dependencies (stdlib-only project)"
	@echo "  sprites           Generate any missing sprite PNGs from the manifest"
	@echo "  sprites-force     Rebuild all sprite PNGs deterministically"
	@echo "  templates         Install Godot $(GODOT_VERSION) export templates if missing"
	@echo "  import            Import project resources headlessly"
	@echo ""
	@echo "Run & Develop:"
	@echo "  run               Launch the game"
	@echo "  editor            Open the Godot editor"
	@echo "  godot-lsp / lsp   Start headless Godot GDScript LSP on port 6005"
	@echo ""
	@echo "Testing & Verification:"
	@echo "  test              Run full GUT suite (unit + integration)"
	@echo "  test-unit         Run GUT unit tests only"
	@echo "  test-integration  Run GUT integration smoke tests"
	@echo "  test-python       Run Python unit tests for verification scripts"
	@echo "  check-coverage    Enforce 100% core unit-test coverage"
	@echo "  check-assets      Validate sprite manifest and PNG alpha channels"
	@echo "  check-orphans     Run the suite with per-test orphan assertions"
	@echo "  deadcode          Find unreferenced GDScript files"
	@echo "  check / ci        Run the full verification gate"
	@echo "  ci-local          Mirror full GitHub Pages CI (check + build-web + smoke-web)"
	@echo ""
	@echo "Linting & Formatting:"
	@echo "  lint              Run Python, GDScript, and Markdown linters (optional tools skipped)"
	@echo "  lint-gd / lint-python / lint-docs  Individual linters"
	@echo "  fmt / fmt-check   Format or check GDScript with gdformat"
	@echo ""
	@echo "Build & Export:"
	@echo "  build             Export the Web build (default artifact)"
	@echo "  build-web         Web build + pinned COI service worker"
	@echo "  build-linux       Linux x86_64 release build"
	@echo "  build-windows     Windows x86_64 release build"
	@echo "  build-macos       macOS universal release build"
	@echo "  build-all         Web, Linux, Windows, and macOS"
	@echo "  serve-web         Serve the web build with COOP/COEP headers"
	@echo ""
	@echo "Cleanup:"
	@echo "  clean             Remove build artifacts"
	@echo "  clean-all         Also remove .godot/ and addons/gut/"

# ==============================================================================
# Setup & Dependencies
# ==============================================================================

check-godot:
	@command -v "$(GODOT)" >/dev/null 2>&1 || { \
		echo "Error: Godot binary '$(GODOT)' not found in PATH."; \
		exit 1; \
	}
	@VERSION="$$("$(GODOT)" --version)"; \
		case "$$VERSION" in \
			4.7.2*) echo "Godot $$VERSION" ;; \
			*) echo "Error: expected Godot 4.7.2, found $$VERSION"; exit 1 ;; \
		esac

check-tools: check-godot
	@echo "Checking local CI/CD & Godot development tools..."
	@command -v "$(PYTHON)" >/dev/null 2>&1 && echo "  python3:       $$($(PYTHON) --version)" || { echo "  python3:       MISSING"; exit 1; }
	@command -v "$(CURL)" >/dev/null 2>&1 && echo "  curl:          OK" || { echo "  curl:          MISSING"; exit 1; }
	@command -v "$(UNZIP)" >/dev/null 2>&1 && echo "  unzip:         OK" || { echo "  unzip:         MISSING"; exit 1; }
	@command -v sha256sum >/dev/null 2>&1 && echo "  sha256sum:     OK" || { echo "  sha256sum:     MISSING"; exit 1; }
	@if [ -n "$(MARKDOWNLINT)" ]; then echo "  markdownlint:  $$($(MARKDOWNLINT) --version)"; else echo "  markdownlint:  optional (not installed)"; fi
	@if [ -n "$(GDLINT)" ]; then echo "  gdlint:        OK"; else echo "  gdlint:        optional (not installed)"; fi
	@if [ -n "$(GDFORMAT)" ]; then echo "  gdformat:      OK"; else echo "  gdformat:      optional (not installed)"; fi
	@if [ -n "$(SOCAT)" ]; then echo "  socat (LSP):   OK"; else echo "  socat (LSP):   optional (not installed)"; fi
	@if [ -n "$(GH)" ]; then echo "  gh CLI:        OK"; else echo "  gh CLI:        optional (not installed)"; fi

deps:
	@if [ ! -f addons/gut/gut_cmdln.gd ]; then $(MAKE) install-gut; else echo "GUT already installed"; fi

install-gut:
	@echo "Installing GUT v$(GUT_VERSION)..."
	@mkdir -p addons/gut
	@TMP_DIR=$$(mktemp -d); \
	$(CURL) -fsSL -o "$$TMP_DIR/gut.zip" "$(GUT_URL)"; \
	$(UNZIP) -q -o "$$TMP_DIR/gut.zip" -d "$$TMP_DIR"; \
	rm -rf addons/gut/*; \
	cp -r "$$TMP_DIR/Gut-$(GUT_VERSION)/addons/gut/"* addons/gut/; \
	rm -rf "$$TMP_DIR"
	@echo "GUT v$(GUT_VERSION) installed."

deps-python:
	@if [ -n "$$VIRTUAL_ENV" ]; then \
		"$(PYTHON)" -m pip install -r scripts/requirements.txt; \
	else \
		if [ ! -x venv/bin/python3 ]; then "$(PYTHON)" -m venv venv; fi; \
		touch venv/.gdignore; \
		venv/bin/python3 -m pip install -r scripts/requirements.txt; \
	fi

sprites:
	$(PYTHON) scripts/generate_sprites.py

sprites-force:
	$(PYTHON) scripts/generate_sprites.py --force

templates:
	@if [ ! -f "$(EXPORT_TEMPLATES_DIR)/web_release.zip" ] || [ ! -f "$(EXPORT_TEMPLATES_DIR)/linux_release.x86_64" ]; then \
		$(MAKE) install-templates; \
	else \
		echo "Godot $(GODOT_VERSION) export templates present in $(EXPORT_TEMPLATES_DIR)"; \
	fi

install-templates:
	@echo "Installing Godot $(GODOT_VERSION) export templates..."
	@mkdir -p "$(EXPORT_TEMPLATES_DIR)"
	@TMP_DIR=$$(mktemp -d); \
	$(CURL) -fSL -o "$$TMP_DIR/templates.tpz" "$(TEMPLATES_URL)"; \
	$(UNZIP) -q -j -o "$$TMP_DIR/templates.tpz" "templates/*" -d "$(EXPORT_TEMPLATES_DIR)/"; \
	rm -rf "$$TMP_DIR"

build-info:
	@printf '{"version":"%s","commit_sha":"%s","project":"Skully Gulch"}\n' "$(RELEASE_VERSION)" "$(GIT_SHA)" > build_info.json

prep-build: build-info
	@mkdir -p "$(BUILD_DIR)"
	@touch "$(BUILD_DIR)/.gdignore"

import: check-godot
	"$(GODOT)" --headless --import --quit

# ==============================================================================
# Run & Develop
# ==============================================================================

run: check-godot
	"$(GODOT)" --path .

godot-lsp: check-godot
	@echo "Starting Godot GDScript LSP on port 6005 (run 'make godot-lsp' in one terminal, then use OpenCode)..."
	"$(GODOT)" --headless --editor --lsp-port 6005 --path .

editor: check-godot
	"$(GODOT)" --editor --path .

lsp: check-godot
	"$(GODOT)" --headless --editor --lsp-port 6005 --path .

# ==============================================================================
# Testing
# ==============================================================================

test: check-godot deps import
	@OUT=$$(mktemp); \
	"$(GODOT)" --headless -s addons/gut/gut_cmdln.gd \
		-gdir=res://tests/unit,res://tests/integration \
		-ginclude_subdirs -gexit -glog=1 >"$$OUT" 2>&1; STATUS=$$?; \
	cat "$$OUT"; \
	if grep -qE "Ignoring script|Parse Error|SCRIPT ERROR" "$$OUT"; then \
		echo "ERROR: GUT output contained script load errors (a dropped suite would pass silently)." >&2; \
		rm -f "$$OUT"; exit 1; \
	fi; \
	rm -f "$$OUT"; exit $$STATUS

test-unit: check-godot deps import
	"$(GODOT)" --headless -s addons/gut/gut_cmdln.gd \
		-gdir=res://tests/unit -ginclude_subdirs -gexit -glog=1

test-integration: check-godot deps import
	"$(GODOT)" --headless -s addons/gut/gut_cmdln.gd \
		-gdir=res://tests/integration -ginclude_subdirs -gexit -glog=1

test-python:
	"$(PYTHON)" -m unittest discover -s tests/python -v

# ==============================================================================
# Linting & Verification
# ==============================================================================

lint: lint-python lint-gd

lint-python:
	@echo "Checking Python verification scripts..."
	$(PYTHON) -B -m py_compile $(PYTHON_SCRIPTS)

lint-gd:
	@if [ -n "$(GDLINT)" ]; then \
		echo "Running gdlint..."; \
		$(GDLINT) scripts tests; \
	else \
		echo "gdlint not found; skipping optional GDScript style lint."; \
	fi

lint-docs:
	@if [ -n "$(MARKDOWNLINT)" ]; then \
		$(MARKDOWNLINT) README.md docs/*.md; \
	else \
		echo "markdownlint not found; skipping optional Markdown lint."; \
	fi

fmt:
	@if [ -n "$(GDFORMAT)" ]; then \
		$(GDFORMAT) scripts tests; \
	else \
		echo "gdformat not found; install gdtoolkit to format GDScript files."; \
		exit 1; \
	fi

fmt-check:
	@if [ -n "$(GDFORMAT)" ]; then \
		$(GDFORMAT) --check scripts tests; \
	else \
		echo "gdformat not found; skipping optional format check."; \
	fi

check-assets:
	$(PYTHON) scripts/check_assets.py

check-coverage:
	$(PYTHON) scripts/check_coverage.py

check-orphans: test
	@echo "Orphan check passed: every GUT test asserts no new orphans."

deadcode:
	$(PYTHON) scripts/check_deadcode.py

check: check-godot lint lint-docs deadcode check-coverage check-assets test-python check-orphans
	@echo "=========================================================="
	@echo "  Skully Gulch local verification passed!"
	@echo "=========================================================="

ci: check

ci-local: check-tools check build-web smoke-web
	@echo "=========================================================="
	@echo "  Skully Gulch full local CI/CD pipeline passed!"
	@echo "=========================================================="

# ==============================================================================
# Build & Export
# ==============================================================================

build: build-web

build-web: check-godot templates prep-build import
	@mkdir -p "$(WEB_DIR)"
	"$(GODOT)" --headless --export-release "Web" "$(WEB_DIR)/index.html"
	cp assets/web/favicon.ico "$(WEB_DIR)/favicon.ico"
	$(CURL) -fsSL -o "$(WEB_DIR)/coi-serviceworker.js" "$(COI_SW_URL)"
	@echo "$(COI_SW_SHA256)  $(WEB_DIR)/coi-serviceworker.js" | sha256sum -c -
	@if ! grep -q 'coi-serviceworker.js' "$(WEB_DIR)/index.html"; then \
		sed -i 's|<head>|<head><script src="coi-serviceworker.js"></script>|g' "$(WEB_DIR)/index.html"; \
	fi
	@if ! grep -q 'favicon.ico' "$(WEB_DIR)/index.html"; then \
		sed -i 's|<head>|<head><link rel="icon" type="image/x-icon" href="favicon.ico" />|g' "$(WEB_DIR)/index.html"; \
	fi
	@echo "Web build exported to $(WEB_DIR)/"

build-linux: check-godot templates prep-build import
	@mkdir -p "$(LINUX_DIR)"
	"$(GODOT)" --headless --export-release "Linux" "$(LINUX_DIR)/SkullyGulch.x86_64"
	@echo "Linux build exported to $(LINUX_DIR)/"

build-windows: check-godot templates prep-build import
	@mkdir -p "$(WINDOWS_DIR)"
	"$(GODOT)" --headless --export-release "Windows Desktop" "$(WINDOWS_DIR)/SkullyGulch.exe"
	@echo "Windows build exported to $(WINDOWS_DIR)/"

build-macos: check-godot templates prep-build import
	@mkdir -p "$(MACOS_DIR)"
	"$(GODOT)" --headless --export-release "macOS" "$(MACOS_DIR)/SkullyGulch.zip"
	@echo "macOS build exported to $(MACOS_DIR)/"

build-all: build-web build-linux build-windows build-macos

smoke-web:
	$(PYTHON) scripts/check_web_export.py "$(WEB_DIR)"

serve-web:
	@test -f "$(WEB_DIR)/index.html" || { echo "Run 'make build-web' first."; exit 1; }
	@echo "Serving $(WEB_DIR) at http://127.0.0.1:8080 (COOP/COEP enabled)..."
	@WEB_DIR="$(WEB_DIR)" "$(PYTHON)" -c 'import functools, http.server, os; Base = http.server.SimpleHTTPRequestHandler; H = type("COIHandler", (Base,), {"end_headers": lambda self: (self.send_header("Cross-Origin-Opener-Policy", "same-origin"), self.send_header("Cross-Origin-Embedder-Policy", "require-corp"), Base.end_headers(self))[2]}); http.server.test(HandlerClass=functools.partial(H, directory=os.environ["WEB_DIR"]), port=8080, bind="127.0.0.1")'

# ==============================================================================
# Cleanup
# ==============================================================================

clean:
	rm -rf "$(BUILD_DIR)" builds build_info.json
	find . -type d -name "__pycache__" -prune -exec rm -rf {} +

clean-all: clean
	rm -rf addons/gut .godot
