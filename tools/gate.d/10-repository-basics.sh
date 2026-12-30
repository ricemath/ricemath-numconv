step "repository basics: files, versions, workflows, links, words, package"
python3 -I tools/check_basics.py --self-test
python3 -I tools/check_basics.py
step "parts list and pkg-config file of the C library"
cargo build --offline --locked --release -p ricemath-numconv-capi
SBOM_DIR=$(mktemp -d)
python3 -I tools/make_sbom.py ricemath-numconv-capi "$SBOM_DIR/capi.cdx.json"
grep -q '"bomFormat": "CycloneDX"' "$SBOM_DIR/capi.cdx.json"
mkdir -p "$SBOM_DIR/pkg/include" "$SBOM_DIR/pkg/lib"
cp capi/include/*.h "$SBOM_DIR/pkg/include/"
cp target/release/libricemath_numconv_capi.so "$SBOM_DIR/pkg/lib/" 2>/dev/null || cp target/release/libricemath_numconv_capi.dylib "$SBOM_DIR/pkg/lib/"
python3 -I tools/c_pkg_config.py "$SBOM_DIR/pkg" ricemath_numconv_capi
PKG_CONFIG_PATH="$SBOM_DIR/pkg/lib/pkgconfig" pkg-config --cflags --libs ricemath_numconv_capi
gcc -std=c99 $(PKG_CONFIG_PATH="$SBOM_DIR/pkg/lib/pkgconfig" pkg-config --cflags ricemath_numconv_capi) capi/examples/roman.c $(PKG_CONFIG_PATH="$SBOM_DIR/pkg/lib/pkgconfig" pkg-config --libs ricemath_numconv_capi) -Wl,-rpath,"$SBOM_DIR/pkg/lib" -o "$SBOM_DIR/example"
"$SBOM_DIR/example" > /dev/null
