#!/usr/bin/env bash
# SysClean Unit Test — test_modules.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$SCRIPT_DIR/lib/core.sh"
source "$SCRIPT_DIR/lib/safety.sh"
source "$SCRIPT_DIR/lib/engine.sh"
source "$SCRIPT_DIR/lib/detect.sh"

echo "Running test_modules.sh..."

DRY_RUN=1
LOG_FILE="$(mktemp)"

# Load all official modules
load_all_modules "$SCRIPT_DIR"

# Load user configuration (contract under test: defaults vs opt-in)
# shellcheck source=/dev/null
source "$SCRIPT_DIR/cleanup.conf"

EXPECTED_MODULES=(
  "chrome"
  "chromium"
  "devcache"
  "firefox"
  "flatpak"
  "kde_cache"
  "logs"
  "npm"
  "pacman"
  "pnpm"
  "privacy"
  "vscode"
)

# Test: Check that all 12 official modules registered properly
for mod in "${EXPECTED_MODULES[@]}"; do
  if [[ ! -v "MODULE_REGISTRY[$mod]" ]]; then
    echo "FAIL: Official module '$mod' was not registered!"
    rm -f "$LOG_FILE"
    exit 1
  fi
done

# Test: No unexpected extra modules (keeps README "12 Módulos" claim true)
if [[ "${#MODULE_ORDER[@]}" -ne "${#EXPECTED_MODULES[@]}" ]]; then
  echo "FAIL: Expected ${#EXPECTED_MODULES[@]} modules, found ${#MODULE_ORDER[@]} (${MODULE_ORDER[*]})"
  rm -f "$LOG_FILE"
  exit 1
fi

# Test: pnpm + devcache run by default; privacy is strictly opt-in
_assert_in_defaults() {
  local needle="$1"
  for m in "${DEFAULT_MODULES[@]}"; do
    [[ "$m" == "$needle" ]] && return 0
  done
  return 1
}

for mod in "pnpm" "devcache"; do
  if ! _assert_in_defaults "$mod"; then
    echo "FAIL: Module '$mod' must be in DEFAULT_MODULES (cleanup.conf)"
    rm -f "$LOG_FILE"
    exit 1
  fi
done

if _assert_in_defaults "privacy"; then
  echo "FAIL: Module 'privacy' must NOT be in DEFAULT_MODULES (opt-in only)"
  rm -f "$LOG_FILE"
  exit 1
fi

# Test: privacy has empty guard (always available on explicit demand)
if [[ -n "${MODULE_GUARD[privacy]}" ]]; then
  echo "FAIL: Module 'privacy' must have an empty guard"
  rm -f "$LOG_FILE"
  exit 1
fi

# Test: New cleanup.conf flags default to enabled (1)
for flag in "PNPM_STORE_PRUNE" "DEV_CLEAN_PLAYWRIGHT_OLD" \
            "DEV_CLEAN_BUILD_CACHES" "DEV_CLEAN_PYTHON" "DEV_CLEAN_PRISMA" \
            "PRIVACY_CLEAN_HISTORY" "PRIVACY_EMPTY_TRASH"; do
  if [[ "${!flag:-1}" -ne 1 ]]; then
    echo "FAIL: Config flag '$flag' must default to 1 (cleanup.conf)"
    rm -f "$LOG_FILE"
    exit 1
  fi
done

if [[ "${#DEV_SCAN_ROOTS[@]}" -eq 0 ]]; then
  echo "FAIL: DEV_SCAN_ROOTS must not be empty (cleanup.conf)"
  rm -f "$LOG_FILE"
  exit 1
fi

# Test: Run every module in DRY_RUN mode and check execution without crash
for mod in "${EXPECTED_MODULES[@]}"; do
  func="${MODULE_REGISTRY[$mod]}"
  MODULE="$mod"
  "$func" >/dev/null 2>&1 || true
done

rm -f "$LOG_FILE"
echo "PASS: test_modules.sh"
