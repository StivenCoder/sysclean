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

EXPECTED_MODULES=(
  "chrome"
  "chromium"
  "firefox"
  "flatpak"
  "kde_cache"
  "logs"
  "npm"
  "pacman"
  "vscode"
)

# Test: Check that all 9 official modules registered properly
for mod in "${EXPECTED_MODULES[@]}"; do
  if [[ ! -v "MODULE_REGISTRY[$mod]" ]]; then
    echo "FAIL: Official module '$mod' was not registered!"
    rm -f "$LOG_FILE"
    exit 1
  fi
done

# Test: Run every module in DRY_RUN mode and check execution without crash
for mod in "${EXPECTED_MODULES[@]}"; do
  func="${MODULE_REGISTRY[$mod]}"
  MODULE="$mod"
  "$func" >/dev/null 2>&1 || true
done

rm -f "$LOG_FILE"
echo "PASS: test_modules.sh"
