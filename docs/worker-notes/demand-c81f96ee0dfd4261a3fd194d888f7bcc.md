Read the project plan and permitted sources before changes.
Reproduce the fraction replay failure and inspect the float reference semantics.
Tighten test assertions to one ULP and use only generator output for oracle data.
Run focused Rust tests and the project gate; record evidence and any limits.
Reproduced nearest_multiples_replay: the strict oracle expects a nonzero residual but the library returns zero. The latest request permits fixing code; preserve all oracle fixtures and compute the residual before float conversion.
Exact integer residual and one final rounding pass all 14 fraction tests and all 22 SVERIF tests. Clippy passes. Added generator cases for cancellation, both signs, maximal denominators, large exact values and subnormals; the expanded fresh replay passes.
The full gate is running and has passed Rust lint, C checks, wasm, Python and Java. The fresh generator now explicitly uses its documented 60-digit precision. An extra Fraction sweep first hit the existing large-input overflow boundary; reran within the supported range.
The supported-range sweep passed 20000 exact Fraction comparisons. Updated the method description and report; removed the stale owner-question claim. The full gate is still in C# package checks; no gate, fixture, or lint rule was weakened.
The gate found a signed-zero compatibility regression in the COBOL replay for -0.75;16. Added a Rust bit-level test that fails first, then made exact zero residuals positive zero. Both Rust suites pass again; rerun the full gate next.
The zero-sign regression test now passes. All 15 fraction tests and 22 SVERIF tests pass; the rerun has passed Rust lint, C and wasm checks and is testing the language bindings again.
The gate rerun passed Java replay and the C# build. Waiting for the remaining package and language checks. No further code changes are planned unless verification finds a defect.
The C# package replay passed all 5778 fixtures and the R install passed. The gate is continuing through the remaining checks; no source edits since the positive-zero correction.
COBOL now passes all fraction fixtures. The workspace tests, 56 packaged-crate tests, validation-report comparison, spec coverage, bibliography and page checks pass. The gate is running no_std and the remaining language checks.
The gate passed no_std host tests, warning-free Rust documentation, the microcontroller build and all 444 Perl tests. It has reached Go checks; the code and generated oracle data remain unchanged.
Go formatting and lint checks passed with zero issues. The gate continues through race tests and the remaining language checks. No additional failures have appeared.
The gate found that the pure Go port still used the old cancellation-prone subtraction, so cgo parity failed. Updated Go to subtract exact big.Rat values and round once; all Go race tests and cgo fixture parity now pass. Rerun the unchanged full gate.
The final gate rerun is active with both Rust and Go residuals corrected. The report records the signed-zero and Go parity findings and their fixes. Awaiting complete cross-language validation.
- 2026-12-27T13:06:54Z launcher: no commit for 60 s; 730 s elapsed. Files changed so far: docs/methods/exact.md, docs/sverif/report.md, docs/worker-notes/demand-c81f96ee0dfd4261a3fd194d888f7bcc.md, go/fraction.go, src/fraction/exact.rs, tests/fraction.rs, tests/sverif.rs, tests/sverif/generated/fresh_points.tsv, tools/sverif/fresh_points.py.
Continued the final gate run after the Go parity fix. Waiting for the next check result; no further implementation changes.
Continued the final gate run after the Go parity fix. Waiting for the next check result; no further implementation changes.
Continued the final gate run after the Go parity fix. Waiting for the next check result; no further implementation changes.
Continued the final gate run after the Go parity fix. Waiting for the next check result; no further implementation changes.
Continued the final gate run after the Go parity fix. Waiting for the next check result; no further implementation changes.
Continued the final gate run after the Go parity fix. Waiting for the next check result; no further implementation changes.
Continued the final gate run after the Go parity fix. Waiting for the next check result; no further implementation changes.
Continued the final gate run after the Go parity fix. Waiting for the next check result; no further implementation changes.
Finished: the unchanged full project gate exited 0 and ended with GATE GREEN. Closed D7.6 in the report. Strict one-ULP checks, generated oracle rows, positive-zero regression and cross-language replay all pass; fixture values and lint rules are unchanged.
