KEY_TAIL: SVERIF-FIX-1-GO-CGO-FRACTION
TITLE: Numconv SVERIF fix 1: add the 14 fraction functions to go/cgo
SIZE: m
DEPENDS_ON: none
TEXT: Finding F1 of docs/sverif/report.md (statements D1.13 and D5.12). go/cgo exposes 12 of the 26 functions and none of the 14 fraction functions of go/fraction.go. Add the 14 functions to go/cgo over the C library, with the same names, error kinds and rounding names as Go pure, and a replay of tests/fixtures/fraction.tsv in go/cgo tests. Turn on the ignored test `go_cgo_has_every_fraction_function` in tests/sverif.rs by removing its `#[ignore]` line. Files it may change: go/cgo/, tests/sverif.rs (the one `#[ignore]` line only). Pass when: `cargo test --offline --test sverif` passes with no ignored test and `tools/gate.sh` exits 0 with last line GATE GREEN.
CRITERIA:
1. Given go/cgo, when its exported function names are listed, then it has the 26 names of go/ (12 old and 14 fraction).
2. Given tests/fixtures/fraction.tsv, when the go/cgo tests run, then every row replays with text equal and the same error kind as Go pure.
3. Given `cargo test --offline --test sverif`, when it runs, then `go_cgo_has_every_fraction_function` passes and no test is ignored.

KEY_TAIL: SVERIF-FIX-2-BINDING-TEST-GAPS
TITLE: Numconv SVERIF fix 2: cover writeFraction, bestFractionExact and the Write error in the binding tests
SIZE: m
DEPENDS_ON: none
TEXT: Finding F3 of docs/sverif/report.md. wasm tests name no writeFraction and no bestFractionExact. No test of capi, wasm or Python names the Write error variant and its mapping (INTERNAL, `other`, NumconvError). Add these tests with oracle values from tests/fixtures and tests/sverif/generated/fresh_points.tsv; type no value by hand. Files it may change: wasm/js/test/, wasm/tests/, capi/tests/, python/tests/. Limits: tests only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given wasm/js/test, when the tests run, then writeFraction and bestFractionExact are called on fresh oracle rows and equal the oracle text.
2. Given a failing writer, when the C library and the Python package report the error, then the status is INTERNAL (or the header name) and the Python error is a NumconvError, each in a test.
3. Given the wasm package, when the Write error is mapped, then NumconvError.kind is `other`, in a test.

KEY_TAIL: SVERIF-FIX-3-DOCS-UNITS-README
TITLE: Numconv SVERIF fix 3: README function list, units, f32 rule and PLAN status
SIZE: m
DEPENDS_ON: none
TEXT: Finding F2 of docs/sverif/report.md (D1.14, D2.19, D6.4, D6.6, D6.8, D6.9). README.md names 15 of 26 functions: add the 11 missing fraction functions. Each fraction doc comment in src/fraction/ says that the value is dimensionless or unit-free (feet and inches: total inches), and that the float functions compute exactly in integers and do not round with f32. PLAN.md status text says seeded: update it to the state of 0.1.0. Spec files get a tolerance line: exact equality for integers and text, 1 ulp for nearest_fraction_error. Change doc comments only, no code. Files it may change: README.md, PLAN.md, spec/fraction.yaml, doc comments in src/fraction/exact.rs. Limits: docs only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given README.md, when each of the 26 function names is searched, then each is found.
2. Given the doc comment of each fraction function, when it is read, then it has the word dimensionless or unit-free, or the unit inches, and the f32 rule for float functions.
3. Given PLAN.md, when its first lines are read, then they do not say `seeded`.
4. Given `tools/gate.sh`, when it runs, then it exits 0 and its last line is GATE GREEN.
