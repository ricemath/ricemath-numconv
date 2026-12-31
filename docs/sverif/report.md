# SVERIF report

Initial check: base 5447632cc15ceb17acfbe94814e4fc6ff3d06e40, date 2026-12-26, grade C.
The statement table updates the reviewed findings and skipped checks.
Rows without R5 evidence retain earlier checks; they are not a new full audit.
The Findings section gives the current grade.
The R2, R3, R4 and repair sections retain historical results.

## Method

Fresh oracle points: `python3 -I tools/sverif/fresh_points.py` makes `tests/sverif/generated/fresh_points.tsv` from the modules `tools/oracle/gen_fixtures.py` and `tools/oracle/gen_fraction.py` (imported, not changed), exact `fractions` and `decimal` arithmetic and mpmath. Upstream: none (PROVENANCE.md says `read: none`). The file has 3 to 18 points per function, none equal to a fixture row after rounding to f64 and f32 (test `fresh_points_are_not_fixtures`). Roman has no fresh point: all of 1..=3999 are fixtures. Tests: `cargo test --offline --test sverif` (all pass, 1 ignored).

## Statements

| Id | Result | Evidence |
|---|---|---|
| D1.1 | yes | src/lib.rs `pub use` lines; every function is called in tests/sverif.rs |
| D1.2 | yes | src/lib.rs `pub use` lines; every function is called in tests/sverif.rs |
| D1.3 | yes | src/lib.rs:14 `pub use error::Error` |
| D1.4 | yes | src/error.rs: InvalidInput, Length, Overflow, Write (`non_exhaustive`); Rounding in src/fraction/exact.rs:29 has HalfEven, HalfUp, TowardZero |
| D1.5 | yes | `mw-test --full tools/sverif/test_recheck.mjs`: original 26 spec signatures match their source modules. This checks the original scope, not the later number forms. |
| D1.6 | yes | The eight original specs list 26 signatures, matching the 12 plus 14 functions of PLAN.md. Later generated number forms add exports outside this audit. |
| D1.7 | yes | spec/roman.yaml and spec/radix.yaml signatures match src (D1.5) |
| D1.8 | yes | The eight original specs require f64 only. Later generated f32 and ratio forms exist; they are outside this original 26-function audit. |
| D1.9 | yes | `grep -rnE 'todo!/unimplemented!/panic!/unreachable!/unwrap\(/expect\(/unsafe' src/` -> only src/lib.rs:5 `#![forbid(unsafe_code)]` |
| D1.10 | yes | `grep -H ^status: spec/*.yaml` -> 8 lines `status: implemented` |
| D1.11 | yes | PROVENANCE.md lines 3-9: `read: none`, no upstream code. Route X (`--upstream-src`) has no source: the upstream column of fresh_points.tsv is `-` |
| D1.12 | yes | no pub item named currency, repeating or language in src/lib.rs; README.md:54 states the limit |
| D1.13 | yes | closed F1: go/cgo/numconvcgo.go and go/cgo/fraction*.go export the 26 names; `cargo test --offline --test sverif` -> go_cgo_has_every_fraction_function ok, 0 ignored |
| D1.14 | yes | closed F2: PLAN.md line 3 `Status: implemented for version 0.1.0. All 26 public functions are implemented.` |
| D2.1 | limit | All 3999 valid integers are already fixtures. `tests/roman.rs::every_numeral_replays_in_both_directions` passes. Fresh Roman text keys exercise readers; they do not supply new writer integers. |
| D2.2 | yes | tests/sverif.rs round_trips_and_properties (1..=3999) |
| D2.3 | yes | tests/sverif.rs fresh_words (15 cardinal, 11 ordinal, 11 ordinal_number fresh points, 10^k and 10^k-1 near each scale, 2^128-1); cardinal_edges |
| D2.4 | yes | tests/sverif.rs cardinal_edges and fresh_words: hyphens, no `and`, `minus`, scales to 10^38 (undecillion) |
| D2.5 | yes | tests/sverif.rs fresh_words (15 cardinal, 11 ordinal, 11 ordinal_number fresh points, 10^k and 10^k-1 near each scale, 2^128-1); cardinal_edges |
| D2.6 | yes | tests/sverif.rs fresh_words (15 cardinal, 11 ordinal, 11 ordinal_number fresh points, 10^k and 10^k-1 near each scale, 2^128-1); cardinal_edges |
| D2.7 | yes | tests/sverif.rs fresh_radix (16 radix, 11 negative_radix, 4 balanced_ternary points; round trip by parse) |
| D2.8 | yes | tests/sverif.rs fresh_radix (16 radix, 11 negative_radix, 4 balanced_ternary points; round trip by parse) |
| D2.9 | yes | tests/sverif.rs fresh_radix (16 radix, 11 negative_radix, 4 balanced_ternary points; round trip by parse) |
| D2.10 | yes | tests/sverif.rs fresh_fractions_exact (6 decimal texts) |
| D2.11 | yes | tests/sverif.rs fresh_fractions_exact (6 doubles, oracle `Fraction(x)`) |
| D2.12 | yes | tests/sverif.rs fresh_fractions_exact (7 points, oracle limit_denominator with tie twin); fraction_properties (error does not grow with N) |
| D2.13 | yes | R5: `tests/sverif.rs::fresh_best_fraction_entry_points_agree` passes in the 24-test replay. Exact dyadic decimal forms compare all three entry points. |
| D2.14 | yes | tests/sverif.rs fresh_fractions_rounded / fresh_fractions_exact / decimal_helpers_agree (d in 1..=2000) |
| D2.15 | yes | tests/sverif.rs fresh_fractions_rounded / fresh_fractions_exact / decimal_helpers_agree (d in 1..=2000) |
| D2.16 | yes | tests/sverif.rs fresh_fractions_rounded / fresh_fractions_exact / decimal_helpers_agree (d in 1..=2000) |
| D2.17 | yes | tests/sverif.rs fresh_fractions_rounded / fresh_fractions_exact / decimal_helpers_agree (d in 1..=2000) |
| D2.18 | yes | tests/sverif.rs fresh_fractions_rounded / fresh_fractions_exact / decimal_helpers_agree (d in 1..=2000) |
| D2.19 | yes | closed: spec/fraction.yaml:37 states `nearest_fraction_error: 1 ulp of the reference value`; fresh_fractions_rounded checks 1 ulp |
| D3.1 | yes | tests/sverif.rs roman_edges_and_errors |
| D3.2 | yes | tests/sverif.rs roman_edges_and_errors (9 texts) |
| D3.3 | yes | tests/sverif.rs cardinal_edges |
| D3.4 | yes | tests/sverif.rs cardinal_edges |
| D3.5 | yes | tests/sverif.rs cardinal_parse_rules (8 texts) and fraction_properties (`zero one`, `one thousand zero`) |
| D3.6 | yes | tests/sverif.rs cardinal_parse_rules |
| D3.7 | yes | tests/sverif.rs radix_edges |
| D3.8 | yes | tests/sverif.rs radix_edges (all 35 bases, MIN and MAX) |
| D3.9 | yes | tests/sverif.rs radix_parse_rules |
| D3.10 | yes | tests/sverif.rs radix_parse_rules |
| D3.11 | yes | tests/sverif.rs short_buffers_give_length_and_keep_out (10 functions) |
| D3.12 | yes | tests/sverif.rs short_buffers_give_length_and_keep_out |
| D3.13 | yes | tests/sverif.rs every_error_variant_is_reachable |
| D3.14 | yes | tests/sverif.rs every_error_variant_is_reachable |
| D3.15 | yes | tests/sverif.rs every_error_variant_is_reachable: Display holds the argument `base` and the function `parse_radix` |
| D3.16 | yes | tests/sverif.rs fraction_errors; is_terminating_decimal(0) does not panic (fraction_properties) |
| D3.17 | yes | tests/sverif.rs fraction_errors (5 functions x 3 values) |
| D3.18 | yes | tests/sverif.rs fraction_special_values (0.0 and -0.0 give 0/1; others ok or Overflow, no panic) |
| D3.19 | yes | tests/sverif.rs fraction_special_values (N=0, N=1, u64::MAX); ties: tests/fraction.rs replays the tie rows of fraction.tsv |
| D3.20 | yes | tests/sverif.rs fraction_special_values (digits 100, 101, 0, i128::MIN) and short_buffers_give_length_and_keep_out |
| D3.21 | yes | tests/sverif.rs fraction_special_values (-7/2, TowardZero on -7/3); HalfUp negative rows are in fraction.tsv |
| D3.22 | yes | tests/sverif.rs cardinal_edges (99/100, 999/1000, 10^6) and roman_edges_and_errors (3, 4, 8, 9, 39, 40, 399, 400) |
| D3.23 | yes | tests/sverif.rs cardinal_edges (u128::MAX) |
| D3.24 | yes | R5: `capi/tests/fractions.rs::double_functions_match_fixtures` passes. The binding Node replay passes wasm fixtures and Python `test_binding_gaps.py`, including exact-double regression checks. |
| D4.1 | yes | tests/sverif.rs round_trips_and_properties (-5000..=5000) and cardinal_edges (extremes) |
| D4.2 | yes | tests/sverif.rs radix_edges (extremes, bases 2..=36), fresh_radix, round_trips_and_properties |
| D4.3 | yes | tests/sverif.rs round_trips_and_properties; digits_length_order_and_uniqueness |
| D4.4 | yes | tests/sverif.rs fraction_properties (1000 pairs of write_fraction then parse_fraction). The best_fraction(decimal text) half was not checked |
| D4.5 | yes | tests/sverif.rs round_trips_and_properties (base 10 and 16, -5000..=5000); base 2 and 8 not compared |
| D4.6 | yes | tests/sverif.rs round_trips_and_properties |
| D4.7 | yes | tests/sverif.rs digits_length_order_and_uniqueness and round_trips_and_properties |
| D4.8 | yes | tests/sverif.rs digits_length_order_and_uniqueness (5 bases, v in 1..3000) |
| D4.9 | yes | tests/sverif.rs digits_length_order_and_uniqueness |
| D4.10 | yes | tests/sverif.rs round_trips_and_properties |
| D4.11 | yes | tests/sverif.rs round_trips_and_properties |
| D4.12 | yes | tests/sverif.rs fraction_properties (5 doubles, N in 1..=300, exact integer error); nearest_fraction_of with x = k/d: fresh point 0.1875;16 and 143.5;4 |
| D4.13 | yes | tests/sverif.rs fraction_properties |
| D4.14 | yes | tests/sverif.rs decimal_helpers_agree |
| D4.15 | yes | R5: `tests/sverif.rs::rounding_modes_obey_ties_and_signs` passes. Integer quotient and remainder cover ties, signs, parity, exact flags and all three modes. |
| D4.16 | yes | tests/sverif.rs fraction_properties (two calls equal) and short_buffers_give_length_and_keep_out (out unchanged) |
| D5.1 | yes | capi/include/ricemath_numconv.h: 26 distinct `rm_numconv_*(` names |
| D5.2 | yes | R5: `mw-test --full -p ricemath-numconv-capi capi/tests/fractions.rs capi/tests/errors.rs`: 25 and 20 tests pass. Includes `write_error_maps_to_internal_status` and null/error contracts. |
| D5.3 | yes | gate step C binding/capi replay -> GATE GREEN (exit 0) |
| D5.4 | yes | gate step C binding/capi replay -> GATE GREEN (exit 0) |
| D5.5 | yes | `bash tools/gate.sh` -> exit 0, last line GATE GREEN (capi replay is a gate step) |
| D5.6 | yes | R5: `mw-test --full tools/sverif/test_fresh_bindings.mjs`: wasm fixture and fresh replay passes, including writeFraction and bestFractionExact. The former F3 test gap is closed. |
| D5.7 | yes | gate step `wasm package: build, JavaScript types, fixture replay under Node` -> green |
| D5.8 | yes | gate step wasm package under Node -> green |
| D5.9 | yes | gate step wasm package under Node -> green |
| D5.10 | yes | go/fraction.go has 14 exported functions, go/ the 12 others |
| D5.11 | yes | gate step `Go: tests with the race detector` -> green; go tests name ErrWrite/WriteError |
| D5.12 | yes | R5: `tests/sverif.rs::go_cgo_has_every_fraction_function` passes. `tools/sverif/test_recheck.mjs` runs `go test -count=1 ./cgo` with cgo enabled; fixture parity and error tests pass. |
| D5.13 | yes | gate step `Go: tests with the race detector` -> green |
| D5.14 | yes | python/pyrmathnumconv/__init__.py `__all__`: 26 function names + NumconvError + NumconvOverflowError; python/tests name each of the 26 |
| D5.15 | yes | gate step `Python wheel: offline build, coverage, fixture replay and four threads` -> green |
| D5.16 | yes | gate step Python wheel -> green |
| D5.17 | yes | gate step Python wheel -> green |
| D5.18 | no | B: Rust, C, pure Go, wasm and Python fresh replays pass. The fifth binding, Go cgo, replays fixtures in go/cgo/fraction_test.go:154, not the fresh table. No fresh_points reference exists under go/cgo. Roman writer freshness also has the finite-domain limit in D2.1. |
| D5.19 | yes | no pyo3 or SIMD directory on the base (`ls`); not a finding |
| D6.1 | yes | every pub fn in src/ has a `# Examples` block (script over the doc comments); the gate runs the doc tests |
| D6.2 | no | C: radix and the three best_fraction entry points now have range sections. src/fraction/exact.rs:156 and :738 still say that a result must fit without naming its integer bounds in their doc comments. F2 remains partly open. |
| D6.3 | yes | doc of the 10 buffer functions names Length (script); the doc of write_roman and the parse functions have no buffer |
| D6.4 | no | C: fraction doc comments state dimensionless or inches. The doc comments in src/roman.rs, src/words.rs, src/parse.rs and src/radix.rs do not state dimensionless or unit-free, as D6.4 requires. |
| D6.5 | yes | R5: `python3 -I tools/bibliography.py --check` exits 0: bibliography: ok, 26 of 26 public functions complete. This verifies the register, not the reading of external sources. |
| D6.6 | no | C: float_to_fraction_exact, best_fraction, nearest_fraction_of and nearest_fraction_error state the integer/f32 rule. write_feet_inches at src/fraction/exact.rs:943 delegates errors but has no such statement in its doc comment. |
| D6.7 | yes | R5: `python3 -I tools/bibliography.py --check` exits 0: bibliography: ok, 26 of 26 public functions complete. |
| D6.8 | yes | R5: `tools/sverif/test_recheck.mjs` checks each of the original 26 spec function names in README.md; the test passes. README retains the English scope. |
| D6.9 | yes | R5: `tools/sverif/test_recheck.mjs` checks all eight specs for missing locators; no missing locator remains. |
| D6.10 | yes | `grep -rnE '/home//dev-[0-9]+' src docs README.md` -> no line outside docs/sverif and worker notes |
| D7.1 | yes | `grep -nE 'ricemath/cargo/subprocess' tools/oracle/*.py` -> no line |
| D7.2 | yes | `ls tests/fixtures` -> MANIFEST fraction.tsv values.tsv; the gate step `fixtures match tests/fixtures/MANIFEST` |
| D7.3 | yes | `cut -f1 tests/fixtures/*.tsv / sort / uniq -c`: cardinal 141, ordinal 139, ordinal_number 139, radix 138, negative_radix 46, balanced_ternary 23, roman 3999 + 10 parse_roman, fraction rows 1137 |
| D7.4 | yes | tools/oracle/gen_fixtures.py `radix()` divides; `roman()` is greedy; words use groups of three digits |
| D7.5 | yes | R5: the focused Rust runs report zero ignored tests. No ignored SVERIF test remains. |
| D7.6 | no | B: Rust fixture and fresh replays use reference-binade spacing and pass. The C fixture assertion at capi/tests/fractions.rs:567 still accepts 1e-15 * abs(x) + 1e-300, wider than one reference ulp. The C fresh replay uses the strict bound; it does not repair that fixture assertion. |
| D7.7 | yes | R5: `tools/sverif/test_recheck.mjs` resolves all 29 named validation references. Focused Rust runs pass: parse 5, radix 5, roman 2, words 3 and fraction 16 tests. |
| D7.8 | yes | the edges of D3 are in tests/sverif.rs; `grep -rn i128::MIN tests` has hits in tests/radix.rs and tests/words.rs |
| D7.9 | not run | R5: whole-gate execution is reserved for merge checks by the task runner. The historical gate result below is not evidence for this base. Merge checks must run tools/gate.sh and obtain exit 0 with last line GATE GREEN. |
| D7.10 | yes | R5: `tools/sverif/test_recheck.mjs` builds the unchanged Roman source and fixture test in a scratch directory; replay passes. Changing only the scratch IV entry to VI makes the same test fail with exit 101. |

## Findings

R5 grades use B for incomplete numerical verification and C for documentation gaps.
The lowest open grade is C. Closed findings have no remaining grade.

| Finding | Status | Grade | Evidence |
|---|---|---|---|
| F1: Go cgo exports | closed | A | `tests/sverif.rs::go_cgo_has_every_fraction_function` passes. The cgo parity test in `tools/sverif/test_recheck.mjs` passes. |
| F2: D6.2, D6.4, D6.6 | open | C | Range and unit review still finds the omissions named in the statement table. Citation locators and the 26-function bibliography check pass. |
| F3: binding calls and Write mapping | closed | A | The 25 C fraction tests, 20 C error tests, and four Node binding checks pass. Fresh replay calls write_fraction and best_fraction_exact. Error mapping checks cover C, wasm and Python. |
| F4a: D5.18 | open | B | Fresh replay is absent from Go cgo. Its fixture parity tests pass, but do not prove the fresh-input claim. |
| F4b: D7.6 | open | B | `capi/tests/fractions.rs:567` retains the wider C fixture tolerance. Strict Rust and C fresh tests pass. |
| F4c: former skipped checks | closed | A | D2.13, D3.24, D4.15, D5.2, D6.5, D7.7 and D7.10 have current direct evidence in the table and R5 section. |

Limits: all valid Roman writer inputs already occur in fixtures. Fresh text keys
exercise Roman readers but cannot create a new valid writer integer.
No finding requires a source forbidden by the source policy.
The missing public-api executable has a source-comparison alternative for the
original 26 signatures. This is not a complete audit of later number forms.
The full gate remains a merge check, with no current pass claimed here.

## Tools that were missing

- `cargo public-api`: unavailable in R5 (`command -v cargo-public-api` exits 1). The original 26 spec signatures pass the source comparison in `tools/sverif/test_recheck.mjs`. This closes the historical SKIPPED check by another method; it does not claim that the tool ran.
- `cargo llvm-cov`: ran: `cargo llvm-cov --offline --summary-only` -> lines 97.29 % (25 of 922 missed), regions 93.02 %. Coverage is not correctness evidence; it only shows that no module is untested.
- Network: not used. mpmath came from the local Python (version in the first line of fresh_points.tsv).

## Ignored tests

`cargo test --offline --test sverif` -> `21 passed; 0 failed; 0 ignored`. No test is ignored.

## Historical gate result

`XDG_CACHE_HOME=<run-local folder> bash tools/gate.sh` -> exit 0, last line `GATE GREEN`. With `TMPDIR` set inside the repository the gate step `package tests` fails (cargo reads the unpacked package as part of the workspace); the passing run used the default temporary folder.


## R2 skipped-statement audit

The new tests use oracle rows from the generator. No fixture value was edited.
`fresh_best_fraction_entry_points_agree` compares exact integer input on 32 rows.
It compares all three entry points on 25 short exact decimal forms of doubles.
Long binary decimal expansions can exceed the decimal parser limits, so they are not used for that comparison.
The oracle uses exact `Fraction` values. Decimal input uses `Decimal(x)`, with no context rounding.
The rounding test computes each expected result from an integer quotient and remainder.
It includes negative zero output, carries, exact results, and ties of both signs.

The C header and the Rust mapping agree on all six status values.
`Write` reaches the wildcard mapping to INTERNAL (5).
It has no path through the public C exports with their fixed internal buffers.
The existing C mapping test checks that branch by source inspection.

The audit does not change the grade or close the four findings listed in F4.


R2 validation: `cargo test --offline --test sverif` passed all 21 tests, with none ignored.
The final focused run took 0.41 seconds.
`cargo clippy --offline --locked --workspace --all-targets -- -D warnings` passed.
`XDG_CACHE_HOME="$PWD/target/cache" bash tools/gate.sh` exited 0.
Its last line was `GATE GREEN`.
The gate ran the C status mapping test and the C, wasm and Python exact-double replays.

## R3 recheck

`cargo test --offline --test sverif` -> `21 passed; 0 failed; 0 ignored`. mpmath imports with the system Python, so no statement is SKIPPED for a missing tool.
Open findings: D5.18 (50 fresh values per function in all bindings), D6.2 (range notes in doc blocks), D7.6 (float tolerance wider than 1 ulp). The lowest open grade is B. The code is not changed in this row.

SVERIF: B 2026-12-27 977c748e608502502bec1ecf55b255f7649941f0

## R3 fix 1: float tolerance

The float assertions use the spacing in the binade of the reference.
Zero and subnormal references use the smallest positive binary64 value.
The checks reject nonfinite values.
The spacing test covers both signs of zero, a subnormal, the smallest normal,
a power of two, a value between powers of two, and the largest finite value.
The old formula fails this test at zero.

The strict fixture replay first exposed cancellation in the library.
For input 0.3333 and denominator 1000000000000, the correct residual is
-167/11258999068426240000. The fixture value is correct.
The library rounded the nearest fraction before subtraction and returned zero.
The residual is now computed in integers and rounded once, with ties to even.
The supported input range and errors stay the same.
Exact residuals remain positive zero. A Rust test checks the zero sign.
The first gate run found this sign difference in the COBOL replay.
The code now preserves the previous zero sign.

The fresh generator adds cancellation, both residual signs, large denominators,
a large integral input, a small input and subnormals.
It computes the oracle error at 60 decimal digits with mpmath.
Only the generator writes the fresh values. No fixture value was changed.

`cargo test --offline --locked --test fraction --test sverif` passed:
15 fraction tests and 22 SVERIF tests.
`cargo clippy --offline --locked --workspace --all-targets -- -D warnings` passed.
An extra sweep through the C boundary compared 20000 supported inputs with
exact Python Fraction residuals. All results matched the rounded reference.
The gate also found the same cancellation in the pure Go port.
Go now subtracts exact big.Rat values before one float conversion.
The Go race tests and cgo parity replay pass.
`XDG_CACHE_HOME="$PWD/target/cache" bash tools/gate.sh` exited 0.
Its last line was `GATE GREEN`. D7.6 is closed.

## R4 recheck

`cargo test --offline --test sverif` -> `24 passed; 0 failed; 0 ignored`. No test is ignored. mpmath imports with the system Python, so no statement is SKIPPED for a missing tool.
Closed: D6.2 (R3 fix 2, the `# Ranges` sections) and D7.6 (R3 fix 1, binade spacing; evidence in the R3 fix 1 section).
Still open: D5.18. Evidence: `cut -f1 tests/sverif/generated/fresh_points.tsv | sort | uniq -c` -> at least 50 rows for each function name, and Rust checks them. `grep -rl fresh_points wasm python go capi` -> only wasm/js/test/fresh.mjs and python/tests/test_binding_gaps.py. The Go and C bindings do not replay the fresh rows. The grade of D5.18 stays B, so the lowest open grade is B.
The code is not changed in this row.

SVERIF: B 2026-12-27 c47d0f2fdd5b301433d445869c2f3dac07c2c620

## Open-finding repair

D5.18 is repaired. The fresh replay checks all function groups in C and Go.
The wasm and Python replays now check each group too. Each replay requires
at least 50 rows per group. Paired parsers read independent oracle text.
No oracle or fixture value was changed. Best-fraction ties accept only the
alternatives listed by the oracle. Decimal checks include the exactness flag.
Residual comparisons use one ulp in the reference binade, with subnormal spacing.

Focused proof:

- `mw-test --full tests/sverif.rs`: 24 passed, zero ignored.
- `mw-test --full -p ricemath-numconv-capi capi/tests/fractions.rs`: 25 passed.
- `mw-test --full tools/sverif/test_fresh_bindings.mjs`: binding replay and sensitivity checks.

The sensitivity test rejects a wrong fraction result and an omitted group.
It changes the replay in memory. It leaves the source and generated table intact.
`docs/sverif/followups.md` records all former open and skipped statements.
The full gate is reserved for merge checks. This repair assigns no grade.

## R5 independent recheck

Reviewed base: a83c0a53ecd853ff56574d32ff8be283d89cf48f. Date: 2026-12-31.
No implementation or fixture value changed. Repair labels were not used as proof.
`python3 -I -c 'import mpmath'` passes; the available version is 1.3.0.
No alternate interpreter or network source is needed.

Current focused evidence:

- `mw-test --full tests/sverif.rs tests/fraction.rs`: 24 and 16 passed; zero ignored.
- `mw-test --full -p ricemath-numconv-capi capi/tests/fractions.rs capi/tests/errors.rs`: 25 and 20 passed; zero ignored.
- `mw-test --full tests/roman.rs tests/radix.rs tests/parse.rs tests/words.rs`: 2, 5, 5 and 3 passed; zero ignored.
- `mw-test --full tools/sverif/test_fresh_bindings.mjs`: four passed. This checks pure Go, Python, wasm and replay sensitivity.
- `mw-test --full tools/sverif/test_recheck.mjs`: six passed. This checks source signatures, spec test references, citation locators, README coverage, cgo parity, Roman mutation and the report grade.
- `python3 -I tools/bibliography.py --check`: exits 0, all 26 functions complete.

The Node binding command requires local build artifacts. Its first run failed
because the C and wasm artifacts were absent. After these focused builds, all
four checks passed:

- `cargo build --offline --locked -p ricemath-numconv-capi`
- `cargo build --offline --locked -p ricemath-numconv-wasm --target wasm32-unknown-unknown`

The cgo check links the release static library. Its build command is
`cargo build --offline --locked --release -p ricemath-numconv-capi`.
The new source check first exposed its own multi-module parsing error; that
parser now reads each module listed in a spec. The report-grade check first
failed because the report lacked a current final grade line. It also caught
a provisional grade B that did not account for the lower documentation grade C.
The unchanged Roman control passes; the changed scratch copy fails as expected.
No mutation reaches the source tree or the fixtures.

The upstream public-function comparison remains inapplicable: the original
provenance lists no upstream implementation. No external implementation was read.
Historical coverage and full-gate claims were not rerun. The task runner reserves
coverage and the full gate for merge checks. This is a test-execution limit,
not a claim that those checks pass on this base.

D5.18 and D7.6 remain grade B. D6.2, D6.4 and D6.6 remain grade C.
The lowest open grade is C. Follow-up rows retain each gap.

SVERIF: C 2026-12-31 a83c0a53ecd853ff56574d32ff8be283d89cf48f
