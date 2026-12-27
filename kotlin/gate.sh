#!/usr/bin/env bash
# Kotlin package gate: build the C library, compile Java and Kotlin, run the tests and the page example.
set -euo pipefail
cd "${BASH_SOURCE[0]%/*}/.."

command -v kotlinc >/dev/null 2>&1 || { echo "SKIPPED: Kotlin: kotlinc is not installed, nothing was tested"; exit 0; }
for tool in javac java python3; do
  command -v "$tool" >/dev/null 2>&1 || { echo "FAILED: Kotlin: $tool is not installed"; exit 1; }
done
KOTLINC_REAL=$(readlink -f "$(command -v kotlinc)")
STDLIB="$(dirname "$KOTLINC_REAL")/../lib/kotlin-stdlib.jar"
[ -f "$STDLIB" ] || { echo "FAILED: Kotlin: kotlin-stdlib.jar is not in ../lib beside $KOTLINC_REAL"; exit 1; }

cargo build --release --offline --locked -p ricemath-numconv-capi
LIB="$PWD/target/release/libricemath_numconv_capi.so"
[ -f "$LIB" ] || { echo "FAILED: Kotlin: $LIB was not built"; exit 1; }

# The replay data is in tests/fixtures. The Java step of tools/gate.sh runs no command that writes it.
OUT=target/kotlin
rm -rf "$OUT"
mkdir -p "$OUT/java" "$OUT/main" "$OUT/test" "$OUT/example"
javac --release 22 -d "$OUT/java" java/src/main/java/com/ricemath/numconv/*.java
kotlinc -Werror -jvm-target 22 -cp "$OUT/java" -d "$OUT/main" kotlin/src/main/kotlin/com/ricemath/numconv/kotlin/*.kt
kotlinc -Werror -jvm-target 22 -cp "$OUT/java:$OUT/main" -d "$OUT/test" kotlin/src/test/kotlin/*.kt

CP="$OUT/test:$OUT/main:$OUT/java:$STDLIB"
run() {
  java --enable-native-access=ALL-UNNAMED -Dricemath.numconv.lib="$LIB" -cp "$1" "${@:2}"
}
for name in coverage replay errors page; do
  echo "== kotlin test: $name"
  run "$CP" TestMainKt "$name" "$PWD"
done

# The example and its output come from the page.
python3 -I - "$OUT/example" <<'PY'
import re, sys
from pathlib import Path
out = Path(sys.argv[1])
text = Path("kotlin/README.md").read_text(encoding="utf-8")
m = re.search(r"## Example\n.*?```kotlin\n(.*?)```.*?\nOutput:\n\n```text\n(.*?)```", text, re.S)
if not m:
    sys.exit("FAILED: Kotlin: the page has no example with its output")
(out / "Example.kt").write_text(m.group(1), encoding="utf-8")
(out / "expected.txt").write_text(m.group(2), encoding="utf-8")
PY
kotlinc -Werror -jvm-target 22 -cp "$OUT/java:$OUT/main" -d "$OUT/example" "$OUT/example/Example.kt"
run "$OUT/example:$OUT/main:$OUT/java:$STDLIB" ExampleKt > "$OUT/example/actual.txt"
diff "$OUT/example/expected.txt" "$OUT/example/actual.txt" || { echo "FAILED: Kotlin: the example output differs from the page"; exit 1; }
echo "Kotlin: tests and the page example passed"
