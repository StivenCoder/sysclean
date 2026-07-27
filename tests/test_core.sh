#!/usr/bin/env bash
# SysClean Unit Test — test_core.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Source core.sh
source "$SCRIPT_DIR/lib/core.sh"

echo "Running test_core.sh..."

# Test: Idempotent sourcing guard
source "$SCRIPT_DIR/lib/core.sh"
if [[ "${_SYSCLEAN_CORE_LOADED:-0}" -ne 1 ]]; then
  echo "FAIL: _SYSCLEAN_CORE_LOADED guard failed"
  exit 1
fi

# Test: human_diff conversions
if [[ "$(human_diff 0)" != *"0"* ]]; then
  echo "FAIL: human_diff 0 failed"
  exit 1
fi

if [[ "$(human_diff -500)" != *"0"* ]]; then
  echo "FAIL: human_diff negative bytes failed"
  exit 1
fi

if [[ "$(human_diff 1048576)" != *"1"* && "$(human_diff 1048576)" != *"MiB"* ]]; then
  echo "FAIL: human_diff 1048576 failed"
  exit 1
fi

# Test: bytes_free returns a positive integer
FREE_BYTES=$(bytes_free)
if ! [[ "$FREE_BYTES" =~ ^[0-9]+$ ]]; then
  echo "FAIL: bytes_free returned non-integer value: $FREE_BYTES"
  exit 1
fi

# Test: run_cmd in DRY_RUN mode
DRY_RUN=1
LOG_FILE="$(mktemp)"
MODULE="test_core"

OUT=$(run_cmd echo "should_not_run_real")
if [[ "$OUT" != *"[DRY-RUN]"* ]]; then
  echo "FAIL: run_cmd in DRY_RUN mode executed command instead of simulating"
  rm -f "$LOG_FILE"
  exit 1
fi

# Test: log_summary prints to STDOUT even when VERBOSE=0 and DRY_RUN=0
VERBOSE=0
DRY_RUN=0
SUMMARY_OUT=$(log_summary "Test summary output" 2>&1)
if [[ "$SUMMARY_OUT" != *"Test summary output"* ]]; then
  echo "FAIL: log_summary did not print to STDOUT in silent mode!"
  rm -f "$LOG_FILE"
  exit 1
fi

# Test: logging functions in DRY_RUN / VERBOSE mode (silencing expected test logs)
VERBOSE=1
DRY_RUN=1
log_info "Test info message" >/dev/null 2>&1
log_warn "Test warn message" >/dev/null 2>&1
log_error "Test error message" >/dev/null 2>&1
log_clean "Test clean message" >/dev/null 2>&1
log_skip "Test skip message" >/dev/null 2>&1

# Verify log file output
LOG_CONTENT=$(cat "$LOG_FILE")
rm -f "$LOG_FILE"

if [[ "$LOG_CONTENT" != *"[INFO] [test_core] Test info message"* ]]; then
  echo "FAIL: log_info content missing in log file"
  exit 1
fi

if [[ "$LOG_CONTENT" != *"[SUMMARY] ["*" Test summary output"* ]]; then
  echo "FAIL: log_summary content missing in log file"
  exit 1
fi

echo "PASS: test_core.sh"
