# Open verification findings

Independent recheck date: 2026-12-31.
Base: a83c0a53ecd853ff56574d32ff8be283d89cf48f. Grade: C.

| Finding | Grade | Work still needed | Proof required |
|---|---|---|---|
| F4a; D5.18 | repaired | `go/cgo/fresh_test.go` replays `tests/sverif/generated/fresh_points.tsv` through cgo for all original 26 functions in 21 groups (at least 50 rows each): independent reader text, exact results, decimal flags and one reference ulp. | `mw-test --full --test-name-pattern="Go cgo parity" tools/sverif/test_recheck.mjs` runs the cgo package, including `TestFreshOracleRowsThroughCgo`, `TestFreshTableMissingGroupFails`, `TestFreshTableWrongResultFails` and the error-kind tests. |
| F2; D6.2 | C | repaired: all original 26 comments state bounds and input restrictions from the eight spec/*.yaml files. | `mw-test --full tests/doc_contract.rs`: original_doc_ranges_match_specs passes. |
| F2; D6.4 | C | repaired: all original 26 comments state dimensionless values or inches. | `mw-test --full tests/doc_contract.rs`: original_doc_units_are_explicit passes. |
| F2; D6.6 | C | repaired: all five float-input comments state exact integer computation and no f32 rounding. The feet-and-inches comment also states the tie rule. | `mw-test --full tests/doc_contract.rs`: five_float_comments_state_integer_and_f32_rules passes. |
| F4b; D7.6 | B | repaired: C fixture replay uses one ulp in the reference binade. Oracle values are unchanged. | `mw-test --full -p ricemath-numconv-capi capi/tests/fractions.rs capi/tests/errors.rs`: 27 fraction tests and 20 error tests pass. `double_functions_match_fixtures` compares every residual row and requires zero, subnormal and cancellation coverage. The two `reference_ulp_*` tests check spacing and reject wider errors and nonfinite values. |

The finite Roman domain is a limit. All 3999 valid writer integers already occur
in fixtures. New valid writer integers outside that set do not exist. Keep the
full-domain fixture replay and the fresh reader text checks; do not call repeated
writer integers fresh values.

No open finding requires a forbidden source. The missing public-api executable
has an alternative source comparison for the original 26 signatures.
Later generated number forms are outside this original audit.

The merge checks must run `tools/gate.sh`: exit 0, last line `GATE GREEN`.
This session cannot run the full gate or coverage checks. It claims no current
gate or coverage result. This execution limit does not change the finding grade.
