#!/usr/bin/env bash
# A copy of the folder without one function must fail the coverage test and name it.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$ROOT/target/cobol/coverage-copy"
mkdir -p "$TMP"
cp -r "$ROOT/cobol/." "$TMP/"
grep -vF 'rm_numconv_write_feet_inches' "$ROOT/cobol/README.md" > "$TMP/README.md"
if out="$(bash "$ROOT/cobol/tests/coverage.sh" "$TMP" 2>&1)"; then
  echo "coverage self-test: the test passed on a folder with a missing function"
  exit 1
fi
case "$out" in
  *write_feet_inches*) echo "COBOL coverage self-test: the missing function is named" ;;
  *) echo "coverage self-test: the function is not named: $out"; exit 1 ;;
esac
