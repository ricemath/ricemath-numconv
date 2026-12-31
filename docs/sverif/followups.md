# Repairs of the independent check

The report keeps its earlier checks as history. This table gives the current
repair evidence. This task assigns no grade.

| Finding | Status | Proof or limit |
|---|---|---|
| D5.18; SVERIF-FIX-R4-1-FRESH-GO-C-REPLAY | repaired | `mw-test --full -p ricemath-numconv-capi capi/tests/fractions.rs`: 25 tests pass. The 21 `fresh_*` tests cover all 26 C exports. `go/fresh_test.go::TestFreshOracleRows` checks all 26 pure Go functions. Each group must have at least 50 rows. |
| D5.18; wasm and Python coverage | repaired | `mw-test --full tools/sverif/test_fresh_bindings.mjs`: Go, Python and wasm replay pass. `wasm/js/test/fresh.mjs` and `python/tests/test_binding_gaps.py::FreshFractionRows.test_all_fresh_functions` check all groups. Paired parsers read oracle text, not writer output. |
| D5.18; Rust reference and fresh input | repaired | `mw-test --full tests/sverif.rs`: 24 tests pass, none ignored. `fresh_points_are_not_fixtures` checks fixture separation. `fresh_rows_per_function_at_least_50` checks each group. The existing generator supplies all values; no generated value changed. |
| D5.18; finite Roman domain | repaired with limit | All 3999 valid integers already occur in fixtures. A new valid integer outside that set cannot exist. The `roman_text` rows use text keys. Tests check both Roman exports on at least 50 of these rows. This is fresh text-key coverage, not new integer coverage. |
| D5.18; sensitivity | repaired | The Node test `fresh replay rejects a wrong result and a missing function group` runs two changes in memory. A wrong fraction result fails equality. An omitted group fails its row minimum. Neither change touches source or generated data. |
| F1; Go cgo function coverage | repaired on the base | `tests/sverif.rs::go_cgo_has_every_fraction_function` passes. It checks the export gap named in F1. Existing Go cgo parity tests remain in the project gate. |
| F2; D6.2, D6.4, D6.5, D6.6, D6.8 and D6.9 | repaired on the base | Range and unit notes are in `src/radix.rs` and `src/fraction/exact.rs`. `python3 -I tools/bibliography.py --check` checks the citation register. The report records the former locator and completeness repairs. |
| F3; missing binding tests and Write mapping | repaired | Fresh C, wasm and Python replay now calls `write_fraction` and `best_fraction_exact` on their own oracle groups. The focused Node command also runs `WriteErrorMapping.test_internal_status_is_numconv_error` and the wasm Write mapping check. `capi/tests/errors.rs` retains the C mapping check. |
| F4; former SKIPPED statements D2.13, D3.24, D4.15, D5.2, D6.5, D7.7 and D7.10 | repaired on the base | The report gives the R2 and R3 checks for each statement. Current `tests/sverif.rs` checks entry-point agreement and rounding modes. C fixture replay checks double inputs. No new external reference is needed for these repairs. |
| F4; D6.2 and D7.6 | repaired on the base | The R3 repair sections give the range notes and integer residual repair. `tests/sverif.rs::reference_ulp_uses_binade_spacing` and `fresh_fractions_rounded` pass. The new binding checks also use one ulp in the reference binade, including zero and subnormals. |
| Missing `cargo public-api` tool; historical SKIPPED entry | cannot close the tool gap in this repository | The tool is not part of this offline checkout. D1.1, D1.2, D1.5 and D1.6 have the export/spec comparison recorded in the report. Installing a tool adds no numerical proof. No statement depends only on the skipped tool. |
| Ignored tests | repaired on the base | The focused Rust runs report zero ignored tests. No passing ignored test remains to enable. |
| D7.9; full gate | reserved for merge checks | The task runner forbids a whole-gate run in this session. Focused tests pass. `tools/gate.sh` must still exit 0 with final line `GATE GREEN` in merge checks. This document does not claim that unrun result. |

Exact text, integer and rational comparisons use equality. The oracle lists both
valid results for some best-fraction ties. Tests accept only those listed results.
Decimal output checks its text and its exactness flag. The float limit is one
binary64 ulp in the reference binade. Subnormal values use the smallest positive
binary64 spacing. Tests reject nonfinite results.
