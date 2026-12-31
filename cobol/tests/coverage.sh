#!/usr/bin/env bash
# Coverage of the COBOL folder: each function of the C header must have a section in
# README.md and a CALL in a test program. Usage: coverage.sh [folder [header]]
# Numeric ABI exceptions are in docs/language-coverage.md.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DIR="${1:-$ROOT/cobol}"
HEADER="${2:-$ROOT/capi/include/ricemath_numconv.h}"
EXCEPTIONS=$(sed -n 's/^| cobol | `\*\([^`]*\)` |.*/\1/p' "$ROOT/docs/language-coverage.md")
missing=""
for name in $(grep -oE 'int32_t rm_numconv_[a-z0-9_]+' "$HEADER" | sed 's/int32_t //'); do
  excluded=false
  for suffix in $EXCEPTIONS; do
    case "$name" in *"$suffix") excluded=true ;; esac
  done
  if "$excluded"; then continue; fi
  if ! grep -qF "### \`$name\`" "$DIR/README.md"; then
    missing="$missing $name(README.md)"
  fi
  if ! grep -qF "\"$name\"" "$DIR"/tests/*.cob; then
    missing="$missing $name(tests)"
  fi
done
if [ -n "$missing" ]; then
  echo "COBOL coverage: not in the folder:$missing"
  exit 1
fi
echo "COBOL coverage: every function of the C header is documented and called in a test"
