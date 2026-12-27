KEY_TAIL: SVERIF-FIX-R4-1-FRESH-GO-C-REPLAY
TITLE: Numconv SVERIF R4 fix 1: replay the fresh rows in Go and C
SIZE: m
DEPENDS_ON: none
TEXT: Finding D5.18 of docs/sverif/report.md. The Go and C bindings do not replay the rows of tests/sverif/generated/fresh_points.tsv; wasm and Python do. No ignored test is involved, because the finding has no Rust test. Files it may change: go/, capi/tests/, tools/gate.sh, docs/sverif/report.md. Limits: tests only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given the rows of fresh_points.tsv, when the Go test runs, then each function has at least 50 rows and the Go results equal the oracle.
2. Given the same rows, when the C test of capi runs, then each function has at least 50 rows and the C results equal the oracle.
3. Given docs/sverif/report.md, when D5.18 is read, then it is closed with the test names as evidence.
