#!/usr/bin/env bash
# SysClean Unit Test — test_cli.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CLEANUP_BIN="$SCRIPT_DIR/cleanup.sh"

echo "Running test_cli.sh..."

# Test: --version
VER_OUT=$(bash "$CLEANUP_BIN" --version)
if [[ "$VER_OUT" != *"2."* ]]; then
  echo "FAIL: --version output invalid: $VER_OUT"
  exit 1
fi

# Test: --help
HELP_OUT=$(bash "$CLEANUP_BIN" --help)
if [[ "$HELP_OUT" != *"SysClean"* ]]; then
  echo "FAIL: --help output missing SysClean header"
  exit 1
fi

# Test: --list-modules
LIST_OUT=$(bash "$CLEANUP_BIN" --list-modules)
if [[ "$LIST_OUT" != *"Módulos Disponibles"* ]]; then
  echo "FAIL: --list-modules output invalid"
  exit 1
fi

# Test: --discover
DISCOVER_OUT=$(bash "$CLEANUP_BIN" --discover 100)
if [[ "$DISCOVER_OUT" != *"Auto-Discovery"* ]]; then
  echo "FAIL: --discover output invalid"
  exit 1
fi

# Test: --dry-run
DRY_OUT=$(bash "$CLEANUP_BIN" --dry-run --verbose 2>&1)
if [[ "$DRY_OUT" != *"MODO DRY-RUN"* ]]; then
  echo "FAIL: --dry-run output missing DRY-RUN notification"
  exit 1
fi

# Test: --modules chrome,npm
MOD_OUT=$(bash "$CLEANUP_BIN" --dry-run --verbose --modules chrome,npm 2>&1)
if [[ "$MOD_OUT" != *"chrome"* ]]; then
  echo "FAIL: --modules chrome,npm did not execute requested modules"
  exit 1
fi

# Test: --modules without argument returns error code 1 (silencing expected error stdout/stderr)
if bash "$CLEANUP_BIN" --modules >/dev/null 2>&1; then
  echo "FAIL: --modules without argument did not exit with error code!"
  exit 1
fi

# Test: unknown option returns error code 1 (silencing expected error stdout/stderr)
if bash "$CLEANUP_BIN" --unknown-option-xyz >/dev/null 2>&1; then
  echo "FAIL: unknown option did not exit with error code!"
  exit 1
fi

echo "PASS: test_cli.sh"
