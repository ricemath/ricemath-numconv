step "Number forms: f64, f32, uncertain, ratio and integer"
python3 -I tools/gen_number_forms.py --check --complete

step "C number forms and indexed examples"
python3 -I tools/gen_capi_number_forms.py --check
cargo test --offline --locked $J -p ricemath-numconv-capi --test number_forms --test generated_number_forms

step "JavaScript number forms: generated files, coverage and example calls"
python3 -I tools/gen_wasm_number_forms.py --check
cargo test --offline --locked $J -p ricemath-numconv-wasm --test number_forms
if have node; then
  cargo build --offline --locked $J --release --target wasm32-unknown-unknown -p ricemath-numconv-wasm
  node wasm/js/test/number_forms.mjs target/wasm32-unknown-unknown/release/ricemath_numconv_wasm.wasm
fi

step "Python number forms"
python3 -I tools/gen_python_number_forms.py --check
