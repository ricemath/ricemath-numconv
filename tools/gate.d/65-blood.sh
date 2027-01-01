#!/usr/bin/env bash
set -euo pipefail
if ! declare -F step >/dev/null; then
  step() { printf '\n== %s\n' "$*"; }
fi
step "Blood: fresh native tests and Rust table replay"
command -v blood >/dev/null 2>&1 || { echo "ERROR: the tool blood is missing"; exit 1; }
node tools/blood/verify.mjs package
node --test tools/blood/verify.test.mjs tools/blood/page.test.mjs
node tools/blood/verify.mjs prepare
cargo run --offline --locked --quiet --example blood_table > target/blood/table.tsv
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood --version) | node tools/blood/verify.mjs version
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood check)
# Read this invocation's output directly. Never accept a store's cached test result.
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood test) | node tools/blood/verify.mjs tests
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood lint)
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood build check.main -o ../replay)
node tools/blood/verify.mjs replay

(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood build example.main -o ../example)
(ulimit -v 8388608 && nice -n 10 target/blood/example) | node tools/blood/page.mjs
