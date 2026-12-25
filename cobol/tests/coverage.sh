#!/usr/bin/env bash
# Coverage of the COBOL folder: each function of the C header must have a section in
# README.md and a CALL in a test program. Usage: coverage.sh [folder [header]]
# The exceptions list is empty: a function needs a reason to be left out.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DIR="${1:-$ROOT/cobol}"
HEADER="${2:-$ROOT/capi/include/ricemath_numconv.h}"
EXCEPTIONS=""
missing=""
for name in $(grep -oE 'int32_t rm_numconv_[a-z0-9_]+' "$HEADER" | sed 's/int32_t //'); do
  case " $EXCEPTIONS " in *" $name "*) continue ;; esac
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
