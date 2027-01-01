# Open verification findings

Independent recheck date: 2027-01-01.
Base: 5838aafaedae88e388cb000982b5af3d934b8cbb. Grade: B.

| Finding | Grade | Limit and reason | Evidence and next step |
|---|---|---|---|
| F4d; D2.1 and D5.18 | B | The valid Roman writer domain has 3999 integers. Each already occurs in fixtures. No new valid writer integer exists, so fresh writer inputs cannot meet the statement as written. | tools/sverif/test_recheck.mjs::Roman fixtures exhaust the valid writer domain proves the domain is exhausted. tests/roman.rs::every_numeral_replays_in_both_directions passes. The owner must decide whether full-domain replay can replace this fresh-input requirement. |

The executable cgo fresh replay, C tolerance and documentation gaps are closed.
Their commands and results are in the R6 section of report.md.
Fresh Roman reader text remains useful; it does not make writer integers fresh.
No forbidden source is needed. No implementation or fixture value was changed.

Merge checks must run tools/gate.sh: exit 0, last line GATE GREEN.
The run instruction reserves the full gate and coverage for merge checks.
No current gate or coverage pass is claimed.
