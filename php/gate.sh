#!/usr/bin/env bash
# Gate of the PHP package: generator check, build of the C library, syntax check, tests, page example.
set -euo pipefail
HERE="${BASH_SOURCE[0]}"
case "$HERE" in */*) HERE="${HERE%/*}" ;; *) HERE="." ;; esac
cd "$HERE/.."

command -v php >/dev/null 2>&1 || { echo "SKIPPED: PHP: php is not installed, nothing was tested"; exit 0; }

if ! php -r 'exit(version_compare(PHP_VERSION, "8.2.0", ">=") ? 0 : 1);'; then
  echo "PHP: version $(php -r 'echo PHP_VERSION;') is older than 8.2"
  exit 1
fi
if ! php -r 'exit(extension_loaded("ffi") ? 0 : 1);'; then
  echo "PHP: the ffi extension is not loaded"
  exit 1
fi

echo "PHP: declarations"
python3 -I tools/gen_php.py --check

echo "PHP: build of the C library"
cargo build --release --offline --locked -p ricemath-numconv-capi
LIB="$PWD/target/release/libricemath_numconv_capi.so"
case "$(uname -s)" in
  Darwin) LIB="$PWD/target/release/libricemath_numconv_capi.dylib" ;;
  MINGW*|MSYS*|CYGWIN*) LIB="$PWD/target/release/ricemath_numconv_capi.dll" ;;
  *) ;;
esac
[ -f "$LIB" ] || { echo "PHP: the C library was not built: $LIB"; exit 1; }

# The replay data is tests/fixtures, which the repository holds. The Java step of tools/gate.sh
# reads the same files and runs no command that writes them.
mkdir -p target/php

echo "PHP: syntax"
while IFS= read -r file; do
  php -l "$file" >/dev/null
done < <(find php/src php/tests -name '*.php' | sort)

echo "PHP: tests"
export RICEMATH_NUMCONV_LIB="$LIB"
for name in coverage replay errors loader page; do
  echo "--- $name"
  php -d ffi.enable=1 "php/tests/${name}_test.php"
done
echo "PHP: gate passed"
