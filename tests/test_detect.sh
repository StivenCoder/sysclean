#!/usr/bin/env bash
# SysClean Unit Test — test_detect.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$SCRIPT_DIR/lib/core.sh"
source "$SCRIPT_DIR/lib/safety.sh"
source "$SCRIPT_DIR/lib/engine.sh"
source "$SCRIPT_DIR/lib/detect.sh"

echo "Running test_detect.sh..."

# Test: Idempotent sourcing guard
source "$SCRIPT_DIR/lib/detect.sh"
if [[ "${_SYSCLEAN_DETECT_LOADED:-0}" -ne 1 ]]; then
  echo "FAIL: _SYSCLEAN_DETECT_LOADED guard failed"
  exit 1
fi

# Test: app_installed for binary present in PATH
if ! app_installed "bash"; then
  echo "FAIL: app_installed did not detect 'bash'"
  exit 1
fi

# Test: app_installed for non-existent binary
if app_installed "sysclean_fake_app_never_installed_99"; then
  echo "FAIL: app_installed returned true for fake app"
  exit 1
fi

# Test: app_installed for config directory match
MOCK_CONFIG_DIR="$HOME/.config/test_mock_app_dir_123"
mkdir -p "$MOCK_CONFIG_DIR"
if ! app_installed "test_mock_app_dir_123"; then
  rmdir "$MOCK_CONFIG_DIR"
  echo "FAIL: app_installed did not detect app from ~/.config/"
  exit 1
fi
rmdir "$MOCK_CONFIG_DIR"

# Test: discover_unknown_caches executes cleanly
DISCOVER_OUT=$(discover_unknown_caches 100000 2>&1)
if [[ "$DISCOVER_OUT" != *"Auto-Discovery"* ]]; then
  echo "FAIL: discover_unknown_caches output missing title header"
  exit 1
fi

echo "PASS: test_detect.sh"
