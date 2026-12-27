KEY_TAIL: SVERIF-FIX-R3-1-FLOAT-TOLERANCE
TITLE: Numconv SVERIF R3 fix 1: float tolerance of at most 1 ulp
SIZE: m
DEPENDS_ON: none
TEXT: Finding D7.6 of docs/sverif/report.md. The tolerance in tests/fraction.rs and tests/sverif.rs is wider than 1 ulp of the reference value. Files it may change: tests/sverif.rs, tests/sverif/generated/fresh_points.tsv, tools/sverif/fresh_points.py, docs/sverif/report.md. Limits: tests only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given fresh oracle values, when nearest_fraction_error runs, then it is within 1 ulp of the reference in a test of tests/sverif.rs.
2. Given tests/sverif.rs, when its float assertions are read, then none allows more than 1 ulp.

KEY_TAIL: SVERIF-FIX-R3-2-DOC-RANGE-NOTES
TITLE: Numconv SVERIF R3 fix 2: state the value ranges in the doc blocks
SIZE: m
DEPENDS_ON: none
TEXT: Finding D6.2 of docs/sverif/report.md. src/radix.rs and src/fraction/exact.rs doc blocks omit the i128 value range and the delegated error bounds. Files it may change: src/radix.rs, src/fraction/exact.rs, spec/radix.yaml, spec/fraction.yaml, docs/methods/, docs/sverif/report.md. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given the doc blocks of the radix functions, when they are read, then each states its argument ranges, including the i128 range.
2. Given best_fraction_exact and its text entry points, when their doc blocks are read, then each states its own error bounds.

KEY_TAIL: SVERIF-FIX-R3-3-FRESH-VALUES-ALL
TITLE: Numconv SVERIF R3 fix 3: 50 fresh values per function in every binding
SIZE: m
DEPENDS_ON: none
TEXT: Finding D5.18 of docs/sverif/report.md. No test supplies 50 fresh values per function across all five bindings. Files it may change: tests/sverif.rs, tools/sverif/fresh_points.py, tests/sverif/generated/fresh_points.tsv, docs/sverif/report.md. Limits: tests only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given the generator, when it runs, then it writes at least 50 fresh rows for each of the 26 functions.
2. Given those rows, when `cargo test --offline --test sverif` runs, then the Rust results equal the oracle on all rows.
