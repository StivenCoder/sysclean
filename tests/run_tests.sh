#!/usr/bin/env bash
# SysClean — Test Suite Runner
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "=========================================="
echo "Running SysClean 100% Coverage Test Suite..."
echo "=========================================="

PASSED=0
FAILED=0
FAILED_TESTS=()

shopt -s nullglob
TEST_FILES=("$SCRIPT_DIR"/test_*.sh)
shopt -u nullglob

if [[ ${#TEST_FILES[@]} -eq 0 ]]; then
  echo "Error: No test files found in $SCRIPT_DIR"
  exit 1
fi

for test_file in "${TEST_FILES[@]}"; do
  test_name=$(basename "$test_file")
  echo "------------------------------------------"
  if bash "$test_file"; then
    PASSED=$((PASSED + 1))
  else
    FAILED=$((FAILED + 1))
    FAILED_TESTS+=("$test_name")
    echo "❌ FAILED: $test_name"
  fi
done

echo "=========================================="
echo "Test Summary: $PASSED Passed, $FAILED Failed (Total: ${#TEST_FILES[@]})"
echo "=========================================="

if [[ "$FAILED" -gt 0 ]]; then
  echo "Failed tests: ${FAILED_TESTS[*]}"
  exit 1
else
  echo "🎉 All tests passed successfully!"
  exit 0
fi
