KEY_TAIL: SVERIF-FIX-R2-1-CITATION-LOCATORS
TITLE: Numconv SVERIF R2 fix 1: fill the 15 missing citation locators
SIZE: m
DEPENDS_ON: none
TEXT: Finding F2 of docs/sverif/report.md (statements D6.5, D6.9). 15 locators in spec/*.yaml are `missing` and tools/bibliography.py --check says 15 of 26 functions complete. Files it may change: spec/*.yaml, docs/methods/, tools/bibliography.py. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given spec/*.yaml, when `grep -c 'locator: "missing"' spec/*.yaml` runs, then every count is 0.
2. Given `python3 -I tools/bibliography.py --check`, when it runs, then it prints 26 of 26 public functions complete.

KEY_TAIL: SVERIF-FIX-R2-2-SKIPPED-CHECKS
TITLE: Numconv SVERIF R2 fix 2: check the 10 statements still SKIPPED
SIZE: m
DEPENDS_ON: none
TEXT: Finding F4 of docs/sverif/report.md (D2.13, D3.24, D4.15, D5.2, D5.18, D6.2, D6.5, D7.6, D7.7, D7.10). Add the property tests (best_fraction_exact and best_fraction_text against best_fraction on fresh values; TowardZero against HalfUp; HalfEven ties) and read the status codes against the header. Files it may change: tests/sverif.rs, tools/sverif/fresh_points.py, tests/sverif/generated/fresh_points.tsv, docs/sverif/report.md. Limits: tests only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given fresh oracle values, when best_fraction_exact and best_fraction_text run, then they equal best_fraction in a test of tests/sverif.rs.
2. Given ties and negative values, when TowardZero, HalfUp and HalfEven run, then the property of D4.15 holds in a test.
3. Given the C header, when the status codes and the Write mapping are read, then they match capi in a test or a cited line.
