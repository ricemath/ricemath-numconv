step "the C library exports the names of the C header"
cargo build --offline --locked --release -p ricemath-numconv-capi
python3 -I tools/check_language_functions.py --exports target/release/libricemath_numconv_capi.so
