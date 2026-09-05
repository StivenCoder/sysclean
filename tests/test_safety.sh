#!/usr/bin/env bash
# SysClean Unit Test — test_safety.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$SCRIPT_DIR/lib/core.sh"
source "$SCRIPT_DIR/lib/safety.sh"

echo "Running test_safety.sh..."

# Test: Idempotent sourcing guard
source "$SCRIPT_DIR/lib/safety.sh"
if [[ "${_SYSCLEAN_SAFETY_LOADED:-0}" -ne 1 ]]; then
  echo "FAIL: _SYSCLEAN_SAFETY_LOADED guard failed"
  exit 1
fi

# Test: Critical protected paths MUST be identified as protected
PROTECTED_PATHS=(
  "$HOME/.gitconfig"
  "$HOME/.git-credentials"
  "$HOME/.config/gh"
  "$HOME/.config/Code/User/settings.json"
  "$HOME/.config/Code/User/keybindings.json"
  "$HOME/.config/google-chrome/Default/Cookies"
  "$HOME/.config/google-chrome/Default/Login Data"
  "$HOME/.config/opencode"
  "$HOME/.gemini"
  "$HOME/.ssh"
  "$HOME/.bashrc"
  "$HOME/.zshrc"
  "$HOME/.zsh_history"
  "$HOME/.zhistory"
  "$HOME/.bash_history"
)

for path in "${PROTECTED_PATHS[@]}"; do
  if ! is_protected "$path"; then
    echo "FAIL: Path '$path' was NOT detected as protected!"
    exit 1
  fi
  # Test with trailing slash
  if ! is_protected "${path}/"; then
    echo "FAIL: Path '${path}/' with trailing slash was NOT detected as protected!"
    exit 1
  fi
  # Test child subpath
  if ! is_protected "${path}/child_file.txt"; then
    echo "FAIL: Subpath '${path}/child_file.txt' was NOT detected as protected!"
    exit 1
  fi
done

# Test: Unprotected temp paths MUST return 1 (not protected)
UNPROTECTED_PATHS=(
  "$HOME/.cache/some_random_app_cache_xyz"
  "/tmp/temp_file.txt"
  "$HOME/.config/google-chrome/Default/Cache"
)

for path in "${UNPROTECTED_PATHS[@]}"; do
  if is_protected "$path"; then
    echo "FAIL: Unprotected path '$path' was incorrectly identified as protected!"
    exit 1
  fi
done

# Test: is_process_running for non-existent process
if is_process_running "sysclean_fake_process_never_exists_12345"; then
  echo "FAIL: is_process_running returned true for fake process"
  exit 1
fi

echo "PASS: test_safety.sh"
