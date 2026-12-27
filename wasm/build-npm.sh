#!/usr/bin/env bash
# Builds wasm/js/numconv.wasm and copies the licence files into wasm/js for the npm package.
set -euo pipefail
cd "$(dirname "$0")/.."
cargo build --locked --release --target wasm32-unknown-unknown -p ricemath-numconv-wasm
cp target/wasm32-unknown-unknown/release/ricemath_numconv_wasm.wasm wasm/js/numconv.wasm
cp LICENSE-MIT LICENSE-APACHE NOTICE wasm/js/
