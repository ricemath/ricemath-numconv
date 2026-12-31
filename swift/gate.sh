#!/usr/bin/env bash
# Swift package gate: build the C library, run the XCTest tests, run the page example and compare.
set -euo pipefail
cd "${BASH_SOURCE[0]%/*}/.."

command -v swift >/dev/null 2>&1 || { echo "SKIPPED: Swift: swift is not installed, nothing was tested"; exit 0; }
command -v python3 >/dev/null 2>&1 || { echo "FAILED: Swift: python3 is not installed"; exit 1; }

cargo build --release --offline --locked -p ricemath-numconv-capi
REL="$PWD/target/release"
[ -f "$REL/libricemath_numconv_capi.so" ] || { echo "FAILED: Swift: $REL/libricemath_numconv_capi.so was not built"; exit 1; }

# The replay data is in tests/fixtures. The Java step of tools/gate.sh runs no command that writes it.
SCRATCH="$PWD/target/swift"
mkdir -p "$SCRATCH"
STORAGE=(--cache-path "$SCRATCH/cache" --config-path "$SCRATCH/configuration" --security-path "$SCRATCH/security")
LINK=(-Xlinker -L -Xlinker "$REL" -Xlinker -rpath -Xlinker "$REL")

LOG="$SCRATCH/test.log"
swift test --package-path swift --scratch-path "$SCRATCH" "${STORAGE[@]}" -Xswiftc -warnings-as-errors "${LINK[@]}" 2>&1 | tee "$LOG"
# swift test fails on a failed test (pipefail). Now check that tests ran.
N=$(grep -E '^[[:space:]]*Executed [0-9]+ tests?' "$LOG" | tail -n 1 | sed -E 's/^[[:space:]]*Executed ([0-9]+) tests?.*/\1/')
[ -n "${N:-}" ] && [ "$N" -gt 0 ] || { echo "FAILED: Swift: no XCTest test was executed"; exit 1; }
if grep -qiE 'skipped|warning:' "$LOG"; then echo "FAILED: Swift: a warning or a skipped test"; exit 1; fi

# The example and its output come from the page.
python3 -I - "$SCRATCH" <<'PY'
import re, sys
from pathlib import Path
out = Path(sys.argv[1])
text = Path("swift/README.md").read_text(encoding="utf-8")
m = re.search(r"## Example\n.*?```swift\n(.*?)```.*?\nOutput:\n\n```text\n(.*?)```", text, re.S)
if not m:
    sys.exit("FAILED: Swift: the page has no example with its output")
(out / "page-example.swift").write_text(m.group(1), encoding="utf-8")
(out / "expected.txt").write_text(m.group(2), encoding="utf-8")
PY
# The program of the package must have the code of the page.
swift build --package-path swift --scratch-path "$SCRATCH" "${STORAGE[@]}" -Xswiftc -warnings-as-errors "${LINK[@]}" --product RiceMathNumconvExample
"$SCRATCH/debug/RiceMathNumconvExample" > "$SCRATCH/actual.txt"
diff "$SCRATCH/expected.txt" "$SCRATCH/actual.txt" || { echo "FAILED: Swift: the example output differs from the page"; exit 1; }
diff "$SCRATCH/page-example.swift" swift/Sources/RiceMathNumconvExample/main.swift || { echo "FAILED: Swift: the example program differs from the page"; exit 1; }
echo "Swift: $N tests and the page example passed"
