#!/usr/bin/env bash
# The gate: every check of the repository. Run from anywhere: nice -n 10 tools/gate.sh
# Offline on purpose: nothing here may reach the network. The last line of a green run is
# "GATE GREEN".
set -euo pipefail
export PATH="$HOME/.local/rlang/bin:$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
if [ -d "$HOME/.local/opt/gnatcheck/gate-bin" ]; then export PATH="$HOME/.local/opt/gnatcheck/gate-bin:$PATH"; fi
cd "$(dirname "$0")/.."
export PATH="$PATH:$HOME/perl5/bin:$HOME/.local/go/bin:$HOME/go/bin"
export PERL5LIB="$HOME/perl5/lib/perl5${PERL5LIB:+:$PERL5LIB}"
JS_TOOLS="${RICEMATH_JS_TOOLS:-$HOME/.local/share/ricemath-js-tools}"; PATH="$JS_TOOLS/node_modules/.bin:$PATH"
# shellcheck source=tools/gate_tools.sh
. tools/gate_tools.sh
# Every tool of the gate is checked first: a run that lacks one fails in its first seconds and names all of them.
GATE_TOOLS="python3 cargo rustc rustup git gcc g++ cc node tsc eslint prettier ruff mypy clang-tidy cppcheck pkg-config
  perl podchecker perlcritic perltidy prove perl-module:FFI::Platypus perl-module:Test2::V0
  go gofmt gofumpt goimports staticcheck golangci-lint R Rscript octave dotnet javac java javadoc jar
  gnat gprbuild gnatformat gnatcheck gnatprove wine x86_64-w64-mingw32-gcc
  rust-target:wasm32-unknown-unknown rust-target:thumbv7em-none-eabihf rust-target:x86_64-pc-windows-gnu
  dir:$JS_TOOLS/node_modules/@types/node dir:$JS_TOOLS/node_modules/typescript-eslint"
# shellcheck disable=SC2086
require_tools $GATE_TOOLS || exit 1
# A review names the base commit of the change: the steps of the languages that the change does not
# touch are left out first. When a step of this shorter gate fails, the whole gate decides.
if [ "$#" -eq 0 ] && [ -n "${SKYBUILD_REVIEW_BASE:-}" ]; then
  mkdir -p target
  if python3 -I tools/gate_scope.py target/gate-scoped.sh; then
    SCOPED=$(cat target/gate-scoped.sh)
    if env -u SKYBUILD_REVIEW_BASE bash -c "$SCOPED" "$PWD/tools/gate.sh"; then exit 0; fi
    printf '\n== A step of the shorter gate failed: the whole gate runs now\n'
  fi
  unset SKYBUILD_REVIEW_BASE
fi
export CARGO_NET_OFFLINE=true
J="-j 2"

step() { printf '\n== %s\n' "$*"; }

python3 -I tools/parts.py --write
python3 -I tools/parts.py --check
python3 -I tools/bibliography.py --write
step "fixtures match tests/fixtures/MANIFEST (standard-library check)"
python3 -I tools/check_fixtures.py

step "each language folder has each function of the C header"
python3 -I tools/check_language_functions.py
python3 -I tools/check_language_functions.py --self-test

step "third-party notices: NOTICE holds the licence texts of the compiled crates"
python3 -I tools/third_party_notices.py --check
python3 -I -c 'import sys; from pathlib import Path; t = Path("wasm/build-npm.sh").read_text(); c = Path(".github/workflows/c-release.yml").read_text(); sys.exit("npm package or C archive lacks NOTICE" if "NOTICE wasm/js/" not in t or "NOTICE" not in c else 0)'

step "C header and export coverage"
python3 -I tools/gen_capi.py --check

step "cargo fmt --check"
cargo fmt --all --check

step "cargo clippy -D warnings"
cargo clippy --offline --locked $J --workspace --all-targets -- -D warnings

step "lint standard v1"
python3 -I tools/lint/check_lints.py
python3 -I tools/lint/check_lints.py --self-test
step "C lint v1"
C_INC="-I capi/include"; C_HEADERS="capi/include/*.h"; C_FILES=$(find capi -name '*.c' 2>/dev/null | sort || true)
if [ -z "$C_FILES" ]; then echo "C lint: this repository has no C files"
elif have gcc; then
  W="-Wall -Wextra -Wpedantic -Werror"
  cargo build --offline --locked $J --release --manifest-path capi/Cargo.toml
  for f in $C_FILES; do gcc -std=c99 $W -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -fanalyzer $C_INC -c "$f" -o /dev/null; done
  for h in $C_HEADERS; do echo "#include \"$h\"" | gcc -std=c11 $W -fsyntax-only -I . -x c -; echo "#include \"$h\"" | g++ -std=c++11 $W -fsyntax-only -I . -x c++ -; done
  if [ -f capi/tests/smoke.c ]; then gcc -std=c99 -g -fsanitize=address,undefined -fno-sanitize-recover=all $C_INC capi/tests/smoke.c target/release/lib*_capi.a -ldl -lpthread -lm -o target/release/lint-asan; target/release/lint-asan > /dev/null; fi
  gcc -std=c99 $W $C_INC capi/examples/roman.c target/release/libricemath_numconv_capi.a -ldl -lpthread -lm -o target/release/capi-example
  if [ "$(target/release/capi-example)" != "$(sed -n '/^```text$/,/^```$/p' docs/c-api.md | sed '1d;$d')" ]; then
    echo "C documentation example output differs"
    exit 1
  fi
  if have clang-tidy; then clang-tidy --config-file=tools/lint/clang-tidy.yaml --quiet $C_FILES -- -std=c99 $C_INC; fi
  if have cppcheck; then cppcheck --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr --std=c99 --quiet $C_INC $C_FILES; fi
fi
step "JavaScript lint v1"
JS_FILES=$(find wasm js tools \( -name '*.js' -o -name '*.mjs' \) 2>/dev/null | sort || true)
if [ -z "$JS_FILES" ]; then echo "JavaScript lint: this repository has no JavaScript files"; fi
for f in $JS_FILES; do if have node; then node --check "$f"; fi; done
if [ -n "$(find wasm/js -name '*.js' 2>/dev/null || true)" ] && have tsc; then tsc -p tools/lint/tsconfig.lint.json; fi
step "wasm package: build, JavaScript types, fixture replay under Node"
if rustup target list --installed 2>/dev/null | grep -qx wasm32-unknown-unknown; then
  cargo build --offline --locked $J --release --target wasm32-unknown-unknown -p ricemath-numconv-wasm
  if have tsc; then tsc -p tools/lint/tsconfig.lint.json; fi
  if have node; then node wasm/js/test/replay.mjs target/wasm32-unknown-unknown/release/ricemath_numconv_wasm.wasm; fi
  if have node; then node wasm/js/test/npm_page_examples.mjs target/wasm32-unknown-unknown/release/ricemath_numconv_wasm.wasm; fi
else
  echo "MISSING TOOL: rust target wasm32-unknown-unknown"; exit 1
fi
step "Python lint v1"
if have ruff; then ruff check --config tools/lint/ruff-baseline.toml $(find tools tests python -name '*.py' | sort); fi
if ! command -v mypy >/dev/null 2>&1; then echo "FAILED: mypy is not installed; the Python type check cannot be skipped" >&2; exit 1; fi
mypy --strict --python-version 3.10 python/pyrmathnumconv python/build_backend.py
step "Python wheel: offline build, coverage, fixture replay and four threads"
cargo build --offline --locked $J --release -p ricemath-numconv-capi
cp LICENSE-MIT LICENSE-APACHE NOTICE python/
python3 -I python/build_backend.py target/python-wheel
python3 -I - <<'PY'
import glob, sys, zipfile
from pathlib import Path
wheels = glob.glob("target/python-wheel/*.whl")
if len(wheels) != 1:
    sys.exit("expected one wheel")
with zipfile.ZipFile(wheels[0]) as wheel:
    for name in ("LICENSE-MIT", "LICENSE-APACHE", "NOTICE"):
        hits = [n for n in wheel.namelist() if n.endswith("/licenses/" + name)]
        if len(hits) != 1:
            sys.exit(f"wheel lacks {name}")
        if wheel.read(hits[0]) != Path(name).read_bytes():
            sys.exit(f"wheel {name} differs from the root file")
PY
for wheel in target/python-wheel/*.whl; do python3 -I python/tests/run_tests.py "$wheel"; done
step "Java binding: javac, fixture replay, javadoc"
for tool in javac java javadoc jar; do
  command -v "$tool" >/dev/null || { echo "$tool is required for the Java binding and is not installed"; exit 1; }
done
mkdir -p target/java/main target/java/test target/java/doc
javac -Xlint:all -Werror --release 22 -d target/java/main java/src/main/java/com/ricemath/numconv/*.java
javac -Xlint:all -Werror --release 22 -cp target/java/main -d target/java/test java/src/test/java/com/ricemath/numconv/*.java
python3 -I java/tools/check_pom.py
case "$(uname -s)" in
  Linux) JAVA_OS=linux; JAVA_LIB=libricemath_numconv_capi.so ;;
  Darwin) JAVA_OS=macos; JAVA_LIB=libricemath_numconv_capi.dylib ;;
  MINGW*|MSYS*|CYGWIN*) JAVA_OS=windows; JAVA_LIB=ricemath_numconv_capi.dll ;;
  *) echo "Unsupported Java gate OS"; exit 1 ;;
esac
case "$(uname -m)" in
  x86_64|amd64) JAVA_ARCH=x86_64 ;;
  aarch64|arm64) JAVA_ARCH=aarch64 ;;
  *) echo "Unsupported Java gate architecture"; exit 1 ;;
esac
JAVA_NATIVE="target/java/resources/native/$JAVA_OS-$JAVA_ARCH"
mkdir -p "$JAVA_NATIVE" target/java/tmp
cp "target/release/$JAVA_LIB" "$JAVA_NATIVE/"
jar --create --file target/java/ricemath-numconv.jar -C target/java/main . -C target/java/resources .
env -u RICEMATH_NUMCONV_LIB -u JAVA_TOOL_OPTIONS -u JDK_JAVA_OPTIONS -u _JAVA_OPTIONS -u LD_LIBRARY_PATH -u DYLD_LIBRARY_PATH java --enable-native-access=ALL-UNNAMED -Djava.library.path= -Djava.io.tmpdir="$PWD/target/java/tmp" -cp target/java/ricemath-numconv.jar:target/java/test com.ricemath.numconv.NumconvTests "$PWD"
if [ -n "$(find target/java/tmp -mindepth 1 -print -quit)" ]; then
  echo "Java loader did not remove its temporary library"; exit 1
fi
env -u RICEMATH_NUMCONV_LIB -u JAVA_TOOL_OPTIONS -u JDK_JAVA_OPTIONS -u _JAVA_OPTIONS java --enable-native-access=ALL-UNNAMED -Djava.library.path= -cp target/java/ricemath-numconv.jar:target/java/test com.ricemath.numconv.LoaderTests
JAVADOC_OUT=$(javadoc -Xdoclint:all -quiet -d target/java/doc java/src/main/java/com/ricemath/numconv/*.java 2>&1 || true)
if printf '%s' "$JAVADOC_OUT" | grep -qi 'warning\|error'; then printf '%s\n' "$JAVADOC_OUT"; exit 1; fi
step "C# binding: build, format, fixture replay"
command -v dotnet >/dev/null || { echo "dotnet is required for the C# binding and is not installed"; exit 1; }
cargo build --offline --locked $J --release -p ricemath-numconv-capi
bash csharp/run-tests.sh
bash csharp/pack-test.sh
bash csharp/pack.sh
step "R package: install, fixture replay, errors and examples"
command -v R >/dev/null || { echo "R is required"; exit 1; }
command -v Rscript >/dev/null || { echo "Rscript is required"; exit 1; }
Rscript -e 'stopifnot(requireNamespace("testthat", quietly = TRUE))'
if have gcc; then
  R_INCLUDE=$(Rscript -e 'cat(R.home("include"))')
  gcc -std=c99 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -fanalyzer -isystem "$R_INCLUDE" -I capi/include -fsyntax-only r/src/numconv.c
fi
export NUMCONV_ROOT="$PWD"
mkdir -p target/r-library
R CMD INSTALL --preclean --clean --library=target/r-library r
R_LIBS="$PWD/target/r-library" Rscript r/tests/run-tests.R
step "Fortran package: build, fixture replay, errors and example"
command -v gfortran >/dev/null || { echo "gfortran is required"; exit 1; }
command -v fpm >/dev/null || { echo "fpm is required"; exit 1; }
cargo build --offline --locked $J --release -p ricemath-numconv-capi
(cd fortran && LD_LIBRARY_PATH="$OLDPWD/target/release${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" NUMCONV_ROOT="$OLDPWD" fpm test --flag "-Wall -Wextra -std=f2018" --link-flag "-L$OLDPWD/target/release")
(cd fortran && LD_LIBRARY_PATH="$OLDPWD/target/release${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" fpm run --example roman --flag "-Wall -Wextra -std=f2018" --link-flag "-L$OLDPWD/target/release")
step "COBOL binding: cobc build, fixture replay, errors and example"
command -v cobc >/dev/null || { echo "cobc (GnuCOBOL 3 or later) is required for the COBOL binding and is not installed"; exit 1; }
cargo build --offline --locked $J --release -p ricemath-numconv-capi
bash cobol/run-tests.sh
if [ "$(cat target/cobol/roman.out)" != "$(sed -n '/^```text$/,/^```$/p' cobol/README.md | sed '1d;$d')" ]; then
  echo "COBOL documentation example output differs"
  exit 1
fi
step "shell lint v1"
for f in $(find tools -name '*.sh' | sort); do bash -n "$f"; done

step "cargo test"
cargo test --offline --locked $J --workspace

step "crate package: unpack it and run its tests as a user gets them (no python3, node or git)"
pkg_root="$PWD"
pkg_tmp=$(mktemp -d "${TMPDIR:-/tmp}/numconv-package.XXXXXX")
trap 'python3 -I -c "import shutil,sys; shutil.rmtree(sys.argv[1], ignore_errors=True)" "$pkg_tmp"' EXIT
cargo package --no-verify --allow-dirty --offline --config "patch.crates-io.ricemath-core.path='$pkg_root/vendor/generated/num-core'"
pkg_crates=("$pkg_root"/target/package/ricemath-numconv-*.crate)
if [ "${#pkg_crates[@]}" -ne 1 ] || [ ! -f "${pkg_crates[0]}" ]; then echo "expected exactly one .crate file"; exit 1; fi
mkdir "$pkg_tmp/unpacked" "$pkg_tmp/bin"
tar -xzf "${pkg_crates[0]}" -C "$pkg_tmp/unpacked"
for tool in cargo rustc cc gcc ld as ar; do
  tool_path=$(command -v "$tool" || true)
  if [ -n "$tool_path" ]; then ln -s "$tool_path" "$pkg_tmp/bin/$tool"; fi
done
for tool in python3 node git; do
  printf '#!/bin/sh\necho "%s is not available in the package test" >&2\nexit 127\n' "$tool" > "$pkg_tmp/bin/$tool"
  chmod +x "$pkg_tmp/bin/$tool"
done
pkg_cargo_home="${CARGO_HOME:-$HOME/.cargo}"
pkg_log="$pkg_tmp/test.log"
if ! (cd "$pkg_tmp"/unpacked/ricemath-numconv-* && env PATH="$pkg_tmp/bin" HOME="$HOME" CARGO_HOME="$pkg_cargo_home" RUSTUP_HOME="${RUSTUP_HOME:-$HOME/.rustup}" CARGO_TARGET_DIR="$pkg_root/target/package-test" cargo test --offline --config "patch.crates-io.ricemath-core.path='$pkg_root/vendor/generated/num-core'" > "$pkg_log" 2>&1); then
  cat "$pkg_log"
  echo "package tests failed"
  exit 1
fi
pkg_sum=0
while IFS= read -r pkg_line; do
  pkg_n="${pkg_line#*test result: ok. }"
  pkg_n="${pkg_n%% passed*}"
  pkg_sum=$((pkg_sum + pkg_n))
done < <(grep -E '^test result: ok\. [0-9]+ passed' "$pkg_log" || true)
echo "package tests passed: $pkg_sum"
if [ "$pkg_sum" -eq 0 ]; then cat "$pkg_log"; echo "package test ran 0 tests"; exit 1; fi
python3 -I -c "import shutil,sys; shutil.rmtree(sys.argv[1], ignore_errors=True)" "$pkg_tmp"
trap - EXIT

step "validation report is made again and matches docs/validation-report.json"
cargo run --offline --locked $J --quiet --example validation_report target/validation-report.json
cmp docs/validation-report.json target/validation-report.json

step "spec files cover every public function"
python3 -I tools/check_specs.py

step "bibliography: every public function shows its sources and method"
python3 -I tests/bibliography/run_tests.py
python3 -I tools/bibliography.py --check

step "language pages cover every function of docs/pages/functions.md"
python3 -I tools/check_pages.py
python3 -I tools/check_pages.py --self-test

step "cargo test --no-default-features (no_std mode on the host)"
cargo test --offline --locked $J --no-default-features

step "cargo doc, warnings are errors"
RUSTDOCFLAGS="-D warnings" cargo doc --offline --locked $J --workspace --no-deps

step "no_std build for a microcontroller target (thumbv7em-none-eabihf)"
if rustup target list --installed 2>/dev/null | grep -qx thumbv7em-none-eabihf; then
  cargo build --offline --locked $J --no-default-features --target thumbv7em-none-eabihf
else
  echo "MISSING TOOL: rust target thumbv7em-none-eabihf"; exit 1
fi

PERL_FILES=$(find perl \( -name '*.pm' -o -name '*.t' -o -name '*.pl' -o -name 'Makefile.PL' \) | sort)
PERL_MODULES=$(find perl -name '*.pm' | sort)

step "Perl: perl -c and podchecker (perl/)"
for f in $PERL_FILES; do perl -Iperl/lib -c "$f"; done
for f in $PERL_MODULES; do
  pod_status=0
  pod_out=$(podchecker -warnings -warnings "$f" 2>&1) || pod_status=$?
  if [ "$pod_status" -ne 0 ] || printf '%s\n' "$pod_out" | grep -Eq '^\*\*\* (ERROR|WARNING)'; then
    printf '%s\n' "$pod_out"; echo "podchecker found a problem in $f"; exit 1
  fi
done

step "Perl: perlcritic severity 3 with perl/.perlcriticrc"
# A lint exception must name a policy and a reason, in every case.
if grep -rnE '##[[:space:]]*no critic' perl --include='*.pm' --include='*.t' --include='*.pl' --include='Makefile.PL' \
  | grep -vE '## *no critic \([A-Za-z]+(::[A-Za-z]+)+\) -- .+'; then
  echo "a no critic line needs a named policy and a ' -- ' reason"; exit 1
fi
if have perlcritic; then
  perlcritic --profile perl/.perlcriticrc $PERL_FILES
fi

step "Perl: perltidy -st shows no change"
if have perltidy; then
  for f in $PERL_FILES; do perltidy --profile=perl/.perltidyrc -st "$f" | diff -u "$f" -; done
fi

step "Perl: tests under prove"
if ! perl -MFFI::Platypus=2.00 -e1 >/dev/null 2>&1; then
  echo "MISSING TOOL: Perl module FFI::Platypus 2.00"; exit 1
elif ! perl -MTest2::V0 -e1 >/dev/null 2>&1; then
  echo "MISSING TOOL: Perl module Test2::V0"; exit 1
else
  cargo build --offline --locked $J --release -p ricemath-numconv-capi
  mkdir -p target/perl
  if [ -f wasm/examples/fixture_results.rs ]; then
    cargo run --offline --locked $J --quiet -p ricemath-numconv-wasm --example fixture_results > target/perl/fixture_results.tsv
  else
    : > target/perl/fixture_results.tsv  # the producer is not on this base; the fixture replay rows add it
  fi
  RICEMATH_NUMCONV_LIB="$PWD/target/release/libricemath_numconv_capi.so" RICEMATH_NUMCONV_RESULTS="$PWD/target/perl/fixture_results.tsv" prove -I perl/lib -r perl/t
fi

export GOTOOLCHAIN=local GOPROXY=off GOWORK=off GOFLAGS=
have_go() { have go; }

if have_go "Go build and vet"; then
  step "Go: build, vet, standard library only (go/)"
  test ! -e go/go.sum
  ! grep -q '^require' go/go.mod
  (cd go && go build ./... && go vet ./...)
fi

if have_go "Go format checks"; then
  step "Go: gofumpt -l and goimports -l print nothing"
  for tool in gofumpt goimports; do
    if have "$tool"; then
      out=$("$tool" -l go)
      if [ -n "$out" ]; then echo "$tool lists:"; echo "$out"; exit 1; fi
    fi
  done
fi

if have_go "Go lint"; then
  step "Go: staticcheck and golangci-lint"
  if have staticcheck; then (cd go && staticcheck ./...); fi
  if have golangci-lint; then
    # The cache lives in the build output, so a host whose home cache is not writable still lints.
    export GOLANGCI_LINT_CACHE="${GOLANGCI_LINT_CACHE:-$PWD/target/golangci-lint-cache}"
    mkdir -p "$GOLANGCI_LINT_CACHE"
    (cd go && golangci-lint run ./...)
  fi
fi

if have_go "Go tests"; then
  step "Go: tests with the race detector, benchmarks once"
  if have cc; then
    (cd go && CGO_ENABLED=1 go test -race -count=1 ./... && CGO_ENABLED=1 go test -run '^$' -bench . -benchtime 1x ./...)
  else
    echo "MISSING TOOL: cc"; exit 1
    (cd go && CGO_ENABLED=0 go test -count=1 ./... && CGO_ENABLED=0 go test -run '^$' -bench . -benchtime 1x ./...)
  fi
fi

if have_go "Go cross builds"; then
  step "Go: cross builds linux/arm64 darwin/arm64 windows/amd64 js/wasm, big-endian linux/s390x"
  for pair in linux/arm64 darwin/arm64 windows/amd64 js/wasm linux/s390x; do
    (cd go && CGO_ENABLED=0 GOOS="${pair%/*}" GOARCH="${pair#*/}" go build ./...)
  done
  (cd go && CGO_ENABLED=0 GOOS=linux GOARCH=s390x go vet ./...)
fi

step "Ada: build with warnings as errors (ada/)"
for tool in gnat gprbuild gnatformat gnatcheck gnatprove; do
  command -v "$tool" >/dev/null || { echo "$tool is required for the Ada steps and is not installed"; exit 1; }
done
ADA_OBJ="$PWD/target/ada"
mkdir -p "$ADA_OBJ"
gprbuild -q -P ada/ricemath_numconv.gpr "-XRICEMATH_ADA_OBJ=$ADA_OBJ"
step "Ada: gnatformat --check"
(cd ada && gnatformat --check -P ricemath_numconv.gpr "-XRICEMATH_ADA_OBJ=$ADA_OBJ")
step "Ada: gnatcheck with ada/gnatcheck.rules"
# gnatcheck -q prints nothing on a finding; its findings go to gnatcheck.out in the object folder.
ADA_CHECK_OUT="$ADA_OBJ/lib/gnatcheck.out"
rm -f "$ADA_CHECK_OUT"
if ! (cd ada && gnatcheck -q -P ricemath_numconv.gpr "-XRICEMATH_ADA_OBJ=$ADA_OBJ" -rules -from=gnatcheck.rules); then
  FINDINGS=$(grep -E '^[^[:space:]]+:[0-9]+:[0-9]+:' "$ADA_CHECK_OUT" 2>/dev/null || true)
  if [ -n "$FINDINGS" ]; then
    printf '%s\n' "$FINDINGS"
  else
    echo "gnatcheck failed and printed no finding with a file, a line and a column"
    echo "looked for: $ADA_CHECK_OUT"
    if [ -f "$ADA_CHECK_OUT" ]; then cat "$ADA_CHECK_OUT"; else echo "no such file"; fi
  fi
  echo "gnatcheck failed"
  exit 1
fi
step "Ada: gnatprove level 2, silver"
(cd ada && gnatprove -q -P ricemath_numconv.gpr "-XRICEMATH_ADA_OBJ=$ADA_OBJ" --level=2 --mode=silver --warnings=error -j 2)
step "Ada: AUnit tests"
gprbuild -q -P ada/tests.gpr "-XRICEMATH_ADA_OBJ=$ADA_OBJ" || { echo "AUnit is required for the Ada tests and the test build failed"; exit 1; }
"$ADA_OBJ/test_runner" | tee "$ADA_OBJ/test.out"
grep -q 'OK' "$ADA_OBJ/test.out"

step "MATLAB: generated files match the C header"
python3 -I tools/matlab/gen_mex.py --check

step "MATLAB: miss_hit mh_style, mh_lint, mh_metric --ci (matlab/)"
for tool in mh_style mh_lint mh_metric; do
  command -v "$tool" >/dev/null || { echo "$tool is required for the MATLAB steps and is not installed"; exit 1; }
done
if grep -rnE 'mh:ignore_style' matlab --include='*.m' | grep -vE 'mh:ignore_style -- [^ ]'; then
  echo "mh:ignore_style needs a reason after ' -- '"
  exit 1
fi
if grep -rnE 'pragma Justify' matlab --include='*.m' | grep -vE 'pragma Justify\(mh_metric, "[^"]+", "[^"]+"\)'; then
  echo "pragma Justify needs a metric and a reason"
  exit 1
fi
mh_style matlab
mh_lint matlab
mh_metric --ci matlab

step "MATLAB: MEX gateway C lint"
for tool in mkoctfile gcc clang-tidy cppcheck; do
  command -v "$tool" >/dev/null || { echo "$tool is required for the MATLAB steps and is not installed"; exit 1; }
done
OCT_INC="$(mkoctfile -p OCTINCLUDEDIR)"
gcc -std=c99 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -fanalyzer -Icapi/include -Imatlab/src -Imatlab/generated -isystem "$OCT_INC" -c matlab/src/mex_core.c -o /dev/null
clang-tidy --config-file=tools/lint/clang-tidy.yaml --quiet matlab/src/mex_core.c -- -std=c99 -Icapi/include -Imatlab/src -Imatlab/generated -isystem "$OCT_INC"
cppcheck --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr --std=c99 --quiet -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c

step "MATLAB: mkoctfile --mex build and Octave tests"
for tool in octave mkoctfile; do
  command -v "$tool" >/dev/null || { echo "$tool is required for the MATLAB steps and is not installed"; exit 1; }
done
MATLAB_START=$SECONDS
cargo build --offline --locked $J --release -p ricemath-numconv-capi
mkdir -p target/matlab
CFLAGS="-std=c99 -O2 -Wall -Wextra -Werror" mkoctfile --mex -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c target/release/libricemath_numconv_capi.a -ldl -lpthread -lm -o target/matlab/ricemath_numconv_mex.mex
cargo run --offline --locked $J --quiet -p ricemath-numconv-wasm --example fixture_results > target/matlab/fixture_results.tsv
RICEMATH_NUMCONV_RESULTS="$PWD/target/matlab/fixture_results.tsv" octave --no-gui --no-window-system --norc --quiet --eval "addpath('matlab/src', 'matlab/generated', 'target/matlab', 'matlab/tests'); exit(run_tests())"
echo "MATLAB build and tests: $((SECONDS - MATLAB_START)) s"

step "Excel: functions.json matches the JSDoc"
if [ -f excel/tools/addin.mjs ] && have node; then
  node excel/tools/addin.mjs functions-json --check
else
  echo "MISSING TOOL: excel/tools/addin.mjs"; exit 1
fi

step "Excel: tsc --strict --noEmit"
if have tsc; then
  tsc -p excel/tsconfig.json --noEmit
  if [ -d "$JS_TOOLS/node_modules/@types/node" ]; then
    tsc --noEmit --strict --erasableSyntaxOnly --allowImportingTsExtensions --module nodenext \
      --moduleResolution nodenext --target es2022 --skipLibCheck --noUncheckedIndexedAccess \
      --verbatimModuleSyntax --types node --typeRoots "$JS_TOOLS/node_modules/@types" excel/tests/*.test.ts
  else
    echo "MISSING TOOL: @types/node"; exit 1
  fi
fi

step "Excel: eslint (typescript-eslint strict) and prettier --check"
if have eslint && [ -d "$JS_TOOLS/node_modules/typescript-eslint" ]; then
  eslint --config excel/eslint.config.mjs --max-warnings 0 excel/src excel/tests
else
  echo "MISSING TOOL: typescript-eslint"; exit 1
fi
if have prettier; then prettier --config excel/package.json --check excel; fi
if grep -rnE 'eslint-disable' excel --include='*.ts' --include='*.mjs' | grep -vE 'eslint-disable-next-line [@a-z0-9/-]+ -- .+'; then
  echo "eslint-disable needs a rule and ' -- <reason>'"
  exit 1
fi

step "Excel: manifest check"
if [ -f excel/manifest.xml ] && have node; then
  node excel/tools/addin.mjs check-manifest
else
  echo "MISSING TOOL: excel/manifest.xml"; exit 1
fi

step "Excel: custom functions under Node over the wasm module"
EXCEL_WASM="$PWD/target/wasm32-unknown-unknown/release/ricemath_numconv_wasm.wasm"
if have node && [ -f "$EXCEL_WASM" ]; then
  RICEMATH_NUMCONV_WASM="$EXCEL_WASM" node --experimental-strip-types --test excel/tests/*.test.ts
else
  echo "MISSING TOOL: node or the wasm build"; exit 1
fi

step "Excel: add-in build"
if [ -f excel/tools/addin.mjs ] && have tsc; then
  node excel/tools/addin.mjs build target/excel/dist
else
  echo "MISSING TOOL: excel/tools/addin.mjs"; exit 1
fi

XLL_CC=x86_64-w64-mingw32-gcc
XLL_TARGET=x86_64-pc-windows-gnu
xll_ready() {
  command -v "$XLL_CC" >/dev/null 2>&1 || { echo "MISSING TOOL: $XLL_CC"; exit 1; }
  rustup target list --installed 2>/dev/null | grep -qx "$XLL_TARGET" || { echo "MISSING TOOL: rust target $XLL_TARGET"; exit 1; }
}
XLL_FLAGS="-std=c11 -O2 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow -Wstrict-prototypes -Wmissing-prototypes -Wcast-qual -Wcast-align -Wformat=2 -Wundef -Wnull-dereference -Wdouble-promotion -Wvla -Icapi/include -Iexcel-xll/src"
XLL_LIB="target/$XLL_TARGET/release/libricemath_numconv_capi.a"
XLL_READY=0
step "XLL: capi static library (windows-gnu)"
if xll_ready; then
  XLL_READY=1
  cargo build --offline --locked $J --release --target "$XLL_TARGET" -p ricemath-numconv-capi
fi
step "XLL: cross build with -Werror"
if [ "$XLL_READY" = 1 ]; then
  mkdir -p target/xll
  XLL_NATIVE=$(cargo rustc --offline --locked $J --release --target "$XLL_TARGET" -p ricemath-numconv-capi --crate-type staticlib -- --print native-static-libs 2>&1 | sed -n 's/.*native-static-libs: //p' | tail -n 1 | sed 's/-lmsvcrt//; s/-lgcc_eh//; s/-lgcc//' || true)
  [ -n "$XLL_NATIVE" ] || XLL_NATIVE="-lkernel32 -ladvapi32 -lntdll -luserenv -lws2_32 -lbcrypt"
  # shellcheck disable=SC2086
  $XLL_CC $XLL_FLAGS -shared -static-libgcc excel-xll/src/xll.c "$XLL_LIB" $XLL_NATIVE -o target/xll/ricemath_numconv.xll
  # shellcheck disable=SC2086
  $XLL_CC $XLL_FLAGS -static-libgcc excel-xll/tests/harness.c "$XLL_LIB" $XLL_NATIVE -o target/xll/harness.exe
else echo "MISSING TOOL: XLL build tools"; exit 1; fi
step "XLL: clang-tidy and cppcheck"
if [ "$XLL_READY" = 1 ]; then
  MINGW_INC=$(echo | $XLL_CC -E -Wp,-v -xc - 2>&1 >/dev/null | sed -n 's/^ *\(\/.*x86_64-w64-mingw32\/include\)$/\1/p' | head -n 1)
  if have clang-tidy; then
    clang-tidy --config-file=excel-xll/.clang-tidy --quiet excel-xll/src/xll.c excel-xll/tests/harness.c -- -std=c11 --target=x86_64-w64-mingw32 -isystem "$MINGW_INC" -Icapi/include -Iexcel-xll/src
  fi
  if have cppcheck; then
    cppcheck --platform=win64 --enable=warning,style,performance,portability --error-exitcode=1 --inline-suppr --std=c11 --quiet -D_WIN64 -Icapi/include -Iexcel-xll/src excel-xll/src/xll.c excel-xll/tests/harness.c
  fi
else echo "MISSING TOOL: XLL build tools"; exit 1; fi
step "XLL: UDF harness under wine"
if [ "$XLL_READY" = 1 ] && have wine; then
  cargo run --offline --locked $J --quiet -p ricemath-numconv-wasm --example fixture_results > target/xll/fixture_results.tsv
  mkdir -p target/xll/wine target/xll/tmp
  env -u DISPLAY -u WAYLAND_DISPLAY TMPDIR="$PWD/target/xll/tmp" XDG_RUNTIME_DIR="$PWD/target/xll/tmp" WINEPREFIX="$PWD/target/xll/wine" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" wine target/xll/harness.exe target/xll/ricemath_numconv.xll target/xll/fixture_results.tsv tests/fixtures
else echo "MISSING TOOL: wine or the XLL build tools"; exit 1; fi

step "Kotlin package tests"
if [ -f kotlin/gate.sh ]; then bash kotlin/gate.sh; else echo "Kotlin: no kotlin/gate.sh, the package is in preparation"; fi
step "PHP package tests"
if [ -f php/gate.sh ]; then bash php/gate.sh; else echo "PHP: no php/gate.sh, the package is in preparation"; fi
step "Swift package tests"
if [ -f swift/gate.sh ]; then bash swift/gate.sh; else echo "Swift: no swift/gate.sh, the package is in preparation"; fi
step "Visual Basic package tests"
if [ -f vb/gate.sh ]; then bash vb/gate.sh; else echo "Visual Basic: no vb/gate.sh, the package is in preparation"; fi
# A step of a task is a file of its own: tools/gate.d/NN-WRITER.sh, in the order of the numbers. It runs in a shell of its own.
for part in tools/gate.d/[0-9][0-9]-*.sh; do
    [ -f "$part" ] || continue
    (. "./$part")
done
printf '\nGATE GREEN\n'
