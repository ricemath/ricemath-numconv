# Open verification findings

Independent recheck date: 2026-12-31.
Base: a83c0a53ecd853ff56574d32ff8be283d89cf48f. Grade: C.

| Finding | Grade | Work still needed | Proof required |
|---|---|---|---|
| F4a; D5.18 | repaired | `go/cgo/fresh_test.go` replays `tests/sverif/generated/fresh_points.tsv` through cgo for all 26 groups (at least 50 rows each): independent reader text, exact results, decimal flags and one reference ulp. Run `cd go && go test -run Fresh ./cgo`. | `TestFreshTableMissingGroupFails` and `TestFreshTableWrongResultFails` show that a missing group or a wrong result fails. |
| F4b; D7.6 | B | Replace the wider C fixture tolerance at `capi/tests/fractions.rs:567`. Do not change oracle values. | Replay C fixtures with finite results and one ulp in the reference binade. Include zero, subnormal and cancellation cases. |
| F2; D6.2 | C | Complete range notes for all original public functions. In particular, decimal_text_to_fraction and parse_fraction say only that the result must fit. | Compare each doc comment with its spec range note. State the integer bounds and applicable input restrictions. |
| F2; D6.4 | C | State the dimensionless unit in the Roman, words, cardinal parser and radix doc comments. | Review all original 26 function comments against D6.4. Fraction comments already state dimensionless or inches. |
| F2; D6.6 | C | State the exact integer and f32 rule in the write_feet_inches comment. | Review all five float-input comments against D6.6. |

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
