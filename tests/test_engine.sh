#!/usr/bin/env bash
# SysClean Unit Test — test_engine.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$SCRIPT_DIR/lib/core.sh"
source "$SCRIPT_DIR/lib/safety.sh"
source "$SCRIPT_DIR/lib/engine.sh"
source "$SCRIPT_DIR/lib/detect.sh"

echo "Running test_engine.sh..."

DRY_RUN=1

# Test: Idempotent sourcing guard
source "$SCRIPT_DIR/lib/engine.sh"
if [[ "${_SYSCLEAN_ENGINE_LOADED:-0}" -ne 1 ]]; then
  echo "FAIL: _SYSCLEAN_ENGINE_LOADED guard failed"
  exit 1
fi

# Test: register_module stores entries correctly
register_module "unit_test_mod" "bash" "unit_test_clean_fn" "Unit test module"

if [[ ! -v "MODULE_REGISTRY[unit_test_mod]" ]]; then
  echo "FAIL: MODULE_REGISTRY did not store unit_test_mod"
  exit 1
fi

if [[ "${MODULE_REGISTRY[unit_test_mod]}" != "unit_test_clean_fn" ]]; then
  echo "FAIL: MODULE_REGISTRY function mismatch"
  exit 1
fi

if [[ "${MODULE_GUARD[unit_test_mod]}" != "bash" ]]; then
  echo "FAIL: MODULE_GUARD mismatch"
  exit 1
fi

# Test: duplicate registration is ignored (idempotent)
register_module "unit_test_mod" "bash" "other_fn" "Duplicate"
if [[ "${MODULE_REGISTRY[unit_test_mod]}" != "unit_test_clean_fn" ]]; then
  echo "FAIL: Duplicate registration overwrote existing module"
  exit 1
fi

# Test: load_all_modules loads official modules and plugins
load_all_modules "$SCRIPT_DIR"
if [[ "${#MODULE_ORDER[@]}" -lt 5 ]]; then
  echo "FAIL: load_all_modules loaded fewer than 5 modules"
  exit 1
fi

# Test: run_modules executes module with satisfied guard
EXEC_RAN=0
register_module "active_test_mod" "" "active_test_fn" "Always runs"
active_test_fn() { EXEC_RAN=1; }
run_modules "active_test_mod" >/dev/null 2>&1
if [[ "$EXEC_RAN" -ne 1 ]]; then
  echo "FAIL: Module with empty guard was not executed"
  exit 1
fi

# Test: run_modules skips module with unsatisfied guard
SKIPPED=0
register_module "skippable_mod" "sysclean_fake_binary_xyz" "skippable_fn" "Should skip"
skippable_fn() { SKIPPED=1; }
run_modules "skippable_mod" >/dev/null 2>&1 || true
if [[ "$SKIPPED" -ne 0 ]]; then
  echo "FAIL: Module with unmet guard was executed"
  exit 1
fi

# Test: run_modules handles unknown module name gracefully
run_modules "non_existent_module_name_123" >/dev/null 2>&1 || true

# Test: list_modules runs cleanly without throwing errors
LIST_OUT=$(list_modules)
if [[ "$LIST_OUT" != *"SysClean"* ]]; then
  echo "FAIL: list_modules output missing title header"
  exit 1
fi

echo "PASS: test_engine.sh"
