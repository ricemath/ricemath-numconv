#!/usr/bin/env bash
# Builds the COBOL example and the fixture replay with cobc, then runs them.
# Run after: cargo build --release -p ricemath-numconv-capi
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/target/cobol"
mkdir -p "$OUT"
command -v cobc >/dev/null || { echo "cobc (GnuCOBOL 3 or later) is required for the COBOL binding and is not installed"; exit 1; }
case "$(cobc --version | head -n 1)" in
  *"GnuCOBOL) 3."*|*"GnuCOBOL) 4."*|*"GnuCOBOL) 5."*) ;;
  *) echo "GnuCOBOL 3 or later is required"; exit 1 ;;
esac
# cobc calls the C compiler named by COB_CC. Use the system one: another gcc on PATH can lack gmp.h.
if [ -z "${COB_CC:-}" ] && [ -x /usr/bin/gcc ]; then export COB_CC=/usr/bin/gcc; fi
for prog in tests/replay tests/fractions examples/roman; do
  cobc -x -free -fstatic-call -Wall -I "$ROOT/cobol/copy" -L "$ROOT/target/release" -l ricemath_numconv_capi \
    -o "$OUT/$(basename "$prog")" "$ROOT/cobol/$prog.cob"
done
export LD_LIBRARY_PATH="$ROOT/target/release${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export NUMCONV_ROOT="$ROOT"
"$OUT/replay"
"$OUT/fractions"
bash "$ROOT/cobol/tests/coverage.sh"
bash "$ROOT/cobol/tests/coverage_selftest.sh"
"$OUT/roman" > "$OUT/roman.out"
cat "$OUT/roman.out"
