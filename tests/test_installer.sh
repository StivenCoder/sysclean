#!/usr/bin/env bash
# SysClean Unit Test — test_installer.sh (XDG Standard)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "Running test_installer.sh..."

# Create isolated test environment for BIN_DIR and XDG_DATA_HOME
TEMP_BASE_DIR=$(mktemp -d)
TEMP_BIN_DIR="$TEMP_BASE_DIR/bin"
TEMP_DATA_DIR="$TEMP_BASE_DIR/share"

# Prevent recursive test execution
export SYSCLEAN_SKIP_TESTS=1

# Test: install.sh copies files to XDG data dir and creates symlink
INST_OUT=$(BIN_DIR="$TEMP_BIN_DIR" XDG_DATA_HOME="$TEMP_DATA_DIR" bash "$SCRIPT_DIR/install.sh" 2>&1)

if [[ ! -d "$TEMP_DATA_DIR/sysclean" ]]; then
  rm -rf "$TEMP_BASE_DIR"
  echo "FAIL: install.sh did not copy application to XDG_DATA_HOME ($TEMP_DATA_DIR/sysclean)"
  exit 1
fi

if [[ ! -L "$TEMP_BIN_DIR/cleanup" ]]; then
  rm -rf "$TEMP_BASE_DIR"
  echo "FAIL: install.sh did not create symlink $TEMP_BIN_DIR/cleanup"
  exit 1
fi

if [[ "$(readlink "$TEMP_BIN_DIR/cleanup")" != "$TEMP_DATA_DIR/sysclean/cleanup.sh" ]]; then
  rm -rf "$TEMP_BASE_DIR"
  echo "FAIL: install.sh symlink target mismatch"
  exit 1
fi

# Test: uninstall.sh removes both symlink and installed data dir
UNINST_OUT=$(BIN_DIR="$TEMP_BIN_DIR" XDG_DATA_HOME="$TEMP_DATA_DIR" bash "$SCRIPT_DIR/uninstall.sh" 2>&1)

if [[ -e "$TEMP_BIN_DIR/cleanup" ]]; then
  rm -rf "$TEMP_BASE_DIR"
  echo "FAIL: uninstall.sh did not remove symlink"
  exit 1
fi

if [[ -d "$TEMP_DATA_DIR/sysclean" ]]; then
  rm -rf "$TEMP_BASE_DIR"
  echo "FAIL: uninstall.sh did not remove XDG application directory"
  exit 1
fi

rm -rf "$TEMP_BASE_DIR"
echo "PASS: test_installer.sh"
