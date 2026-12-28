#!/usr/bin/env bash
# Visual Basic gate: build the C library and the VB projects, run the tests and the page example.
set -euo pipefail
cd "${BASH_SOURCE[0]%/*}/.."

command -v dotnet >/dev/null 2>&1 || { echo "SKIPPED: Visual Basic: dotnet is not installed, nothing was tested"; exit 0; }
command -v python3 >/dev/null 2>&1 || { echo "FAILED: Visual Basic: python3 is not installed"; exit 1; }
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1

cargo build --release --offline --locked -p ricemath-numconv-capi
LIB="$PWD/target/release/libricemath_numconv_capi.so"
[ -f "$LIB" ] || { echo "FAILED: Visual Basic: $LIB was not built"; exit 1; }

# The replay data is in tests/fixtures. No command of the C# step of tools/gate.sh writes it.
OUT=target/vb
rm -rf "$OUT"
mkdir -p "$OUT/nosrc" "$OUT/example"
NOSRC="$PWD/$OUT/nosrc"

# The example and its output come from the page.
python3 -I - "$OUT/example" <<'PY'
import re, sys
from pathlib import Path
out = Path(sys.argv[1])
text = Path("vb/README.md").read_text(encoding="utf-8")
m = re.search(r"## Example\n.*?```vb\n(.*?)```.*?\nOutput:\n\n```text\n(.*?)```", text, re.S)
if not m:
    sys.exit("FAILED: Visual Basic: the page has no example with its output")
(out / "page-example.vb").write_text(m.group(1), encoding="utf-8")
(out / "expected.txt").write_text(m.group(2), encoding="utf-8")
PY
diff "$OUT/example/page-example.vb" vb/example/Program.vb || { echo "FAILED: Visual Basic: vb/example/Program.vb differs from the page"; exit 1; }

for proj in vb/tests/RiceMath.Numconv.Vb.Tests.vbproj vb/example/Example.vbproj; do
  dotnet build "$proj" -c Release -warnaserror "-p:RestoreSources=$NOSRC" -o "$OUT/out/$(basename "$proj" .vbproj)"
done

export RICEMATH_NUMCONV_LIB="$LIB"
dotnet "$OUT/out/RiceMath.Numconv.Vb.Tests/RiceMath.Numconv.Vb.Tests.dll" "$PWD"
dotnet "$OUT/out/Example/Example.dll" > "$OUT/example/actual.txt"
diff "$OUT/example/expected.txt" "$OUT/example/actual.txt" || { echo "FAILED: Visual Basic: the example output differs from the page"; exit 1; }
echo "Visual Basic: tests and the page example passed"
