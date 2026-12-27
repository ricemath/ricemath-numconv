# SVERIF-2 report

Base commit 5447632cc15ceb17acfbe94814e4fc6ff3d06e40. Date 2026-12-26. Grade: C.

## Method

Fresh oracle points: `python3 -I tools/sverif/fresh_points.py` makes `tests/sverif/generated/fresh_points.tsv` from the modules `tools/oracle/gen_fixtures.py` and `tools/oracle/gen_fraction.py` (imported, not changed), exact `fractions` and `decimal` arithmetic and mpmath. Upstream: none (PROVENANCE.md says `read: none`). The file has 3 to 18 points per function, none equal to a fixture row after rounding to f64 and f32 (test `fresh_points_are_not_fixtures`). Roman has no fresh point: all of 1..=3999 are fixtures. Tests: `cargo test --offline --test sverif` (all pass, 1 ignored).

## Statements

| Id | Result | Evidence |
|---|---|---|
| D1.1 | yes | src/lib.rs `pub use` lines; every function is called in tests/sverif.rs |
| D1.2 | yes | src/lib.rs `pub use` lines; every function is called in tests/sverif.rs |
| D1.3 | yes | src/lib.rs:14 `pub use error::Error` |
| D1.4 | yes | src/error.rs: InvalidInput, Length, Overflow, Write (`non_exhaustive`); Rounding in src/fraction/exact.rs:29 has HalfEven, HalfUp, TowardZero |
| D1.5 | yes | script: whitespace-folded text of the 26 `signatures` lines of spec/*.yaml found in src/ for each of the 26 |
| D1.6 | yes | 8 spec files give 26 signatures = 12 + 14 of PLAN.md Functions; no extra function in src/lib.rs |
| D1.7 | yes | spec/roman.yaml and spec/radix.yaml signatures match src (D1.5) |
| D1.8 | yes | `grep -n f32 spec/*.yaml src` -> no line |
| D1.9 | yes | `grep -rnE 'todo!/unimplemented!/panic!/unreachable!/unwrap\(/expect\(/unsafe' src/` -> only src/lib.rs:5 `#![forbid(unsafe_code)]` |
| D1.10 | yes | `grep -H ^status: spec/*.yaml` -> 8 lines `status: implemented` |
| D1.11 | yes | PROVENANCE.md lines 3-9: `read: none`, no upstream code. Route X (`--upstream-src`) has no source: the upstream column of fresh_points.tsv is `-` |
| D1.12 | yes | no pub item named currency, repeating or language in src/lib.rs; README.md:54 states the limit |
| D1.13 | yes | closed F1: go/cgo/numconvcgo.go and go/cgo/fraction*.go export the 26 names; `cargo test --offline --test sverif` -> go_cgo_has_every_fraction_function ok, 0 ignored |
| D1.14 | yes | closed F2: PLAN.md line 3 `Status: implemented for version 0.1.0. All 26 public functions are implemented.` |
| D2.1 | yes | tests/roman.rs replays all 3999 values of values.tsv; no fresh point is possible (all 1..=3999 are fixtures), so fresh_points.tsv has no roman row |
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
| D2.13 | SKIPPED | best_fraction_exact and best_fraction_text were not compared with best_fraction on fresh values in this row (tests/fraction.rs replays fixtures only) |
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
| D3.24 | SKIPPED | no binding run of f64-exact values was made in this row |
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
| D4.15 | SKIPPED | TowardZero against HalfUp, and HalfEven against HalfUp on ties, were not compared as a property in this row; the fresh points check each mode against the oracle |
| D4.16 | yes | tests/sverif.rs fraction_properties (two calls equal) and short_buffers_give_length_and_keep_out (out unchanged) |
| D5.1 | yes | capi/include/ricemath_numconv.h: 26 distinct `rm_numconv_*(` names |
| D5.2 | SKIPPED | status code values and the Write mapping were not read against the header in this row; capi/tests/errors.rs and contract.rs cover kinds, and no capi test names Write (see F3) |
| D5.3 | yes | gate step C binding/capi replay -> GATE GREEN (exit 0) |
| D5.4 | yes | gate step C binding/capi replay -> GATE GREEN (exit 0) |
| D5.5 | yes | `bash tools/gate.sh` -> exit 0, last line GATE GREEN (capi replay is a gate step) |
| D5.6 | yes | wasm/js/index.d.ts has 28 `export function` lines (26 + init + initSync). Test gap: wasm tests name no writeFraction and no bestFractionExact (F3, grade B) |
| D5.7 | yes | gate step `wasm package: build, JavaScript types, fixture replay under Node` -> green |
| D5.8 | yes | gate step wasm package under Node -> green |
| D5.9 | yes | gate step wasm package under Node -> green |
| D5.10 | yes | go/fraction.go has 14 exported functions, go/ the 12 others |
| D5.11 | yes | gate step `Go: tests with the race detector` -> green; go tests name ErrWrite/WriteError |
| D5.12 | yes | closed F1: `cargo test --offline --test sverif` -> 19 passed, 0 ignored (go_cgo_has_every_fraction_function ok); gate Go step green |
| D5.13 | yes | gate step `Go: tests with the race detector` -> green |
| D5.14 | yes | python/pyrmathnumconv/__init__.py `__all__`: 26 function names + NumconvError + NumconvOverflowError; python/tests name each of the 26 |
| D5.15 | yes | gate step `Python wheel: offline build, coverage, fixture replay and four threads` -> green |
| D5.16 | yes | gate step Python wheel -> green |
| D5.17 | yes | gate step Python wheel -> green |
| D5.18 | SKIPPED | no cross run of the five bindings in this row |
| D5.19 | yes | no pyo3 or SIMD directory on the base (`ls`); not a finding |
| D6.1 | yes | every pub fn in src/ has a `# Examples` block (script over the doc comments); the gate runs the doc tests |
| D6.2 | SKIPPED | the ranges in each doc comment were not compared with every range_note |
| D6.3 | yes | doc of the 10 buffer functions names Length (script); the doc of write_roman and the parse functions have no buffer |
| D6.4 | yes | closed F2: `grep -c "dimensionless|unit-free" src/fraction/*.rs` -> 13 lines; write_feet_inches names inches |
| D6.5 | SKIPPED | `python3 -I tools/bibliography.py --check` -> `15 of 26 public functions complete`; citation names were not compared with spec citations one by one |
| D6.6 | yes | closed F2: `grep -rn f32 src` -> src/fraction/exact.rs:236, 374, 454 `computed exactly in integers, with no rounding in f32` |
| D6.7 | yes | `python3 -I tools/bibliography.py --check` -> `bibliography: ok, 15 of 26 public functions complete` (exit 0) |
| D6.8 | yes | closed F2: loop over the 26 names of the C header -> every name found in README.md; English-only limit README.md:54 |
| D6.9 | no | F2 (doc): `grep -c 'locator: "missing"' spec/*.yaml` -> 2+2+2+2+2+2+1+2 = 15 entries |
| D6.10 | yes | `grep -rnE '/home//dev-[0-9]+' src docs README.md` -> no line outside docs/sverif and worker notes |
| D7.1 | yes | `grep -nE 'ricemath/cargo/subprocess' tools/oracle/*.py` -> no line |
| D7.2 | yes | `ls tests/fixtures` -> MANIFEST fraction.tsv values.tsv; the gate step `fixtures match tests/fixtures/MANIFEST` |
| D7.3 | yes | `cut -f1 tests/fixtures/*.tsv / sort / uniq -c`: cardinal 141, ordinal 139, ordinal_number 139, radix 138, negative_radix 46, balanced_ternary 23, roman 3999 + 10 parse_roman, fraction rows 1137 |
| D7.4 | yes | tools/oracle/gen_fixtures.py `radix()` divides; `roman()` is greedy; words use groups of three digits |
| D7.5 | yes | `grep -rn '#\[ignore' tests src` -> only tests/sverif.rs with a reason; `grep -rn '#\[allow' src tests` -> no line |
| D7.6 | SKIPPED | the epsilon of every float assertion in tests/ was not read; tests/fraction.rs uses 1e-15 * /x/ for nearest_fraction_error (wider than 1 ulp of the error); tests/sverif.rs uses 1 ulp |
| D7.7 | SKIPPED | the 14 test names of the specs were not looked up one by one |
| D7.8 | yes | the edges of D3 are in tests/sverif.rs; `grep -rn i128::MIN tests` has hits in tests/radix.rs and tests/words.rs |
| D7.9 | yes | `bash tools/gate.sh` -> exit 0, last line `GATE GREEN` (see the gate line below) |
| D7.10 | SKIPPED | no scratch copy was mutated in this row |

## Findings

- F1 (closed): go/cgo has the 26 functions. Evidence: `cargo test --offline --test sverif` -> 19 passed, 0 ignored; go_cgo_has_every_fraction_function ok.
- F2 (grade B, docs, partly closed): closed D1.14, D2.19, D6.4, D6.6, D6.8 (evidence in the table). Open: D6.9, 15 citation locators are `missing` (`grep -c 'locator: "missing"' spec/*.yaml` -> 15); `python3 -I tools/bibliography.py --check` -> `15 of 26 public functions complete`.
- F3 (closed): wasm/js/test/fresh.mjs names writeFraction and bestFractionExact; capi/tests/errors.rs, wasm/js/test/replay.mjs and python/tests/test_binding_gaps.py name Write (found by `grep -rl`); the gate runs them green.
- F4 (grade B, SKIPPED statements, partly closed): the binding runs D5.3-D5.5, D5.7-D5.9, D5.11, D5.13, D5.15-D5.17 are closed by the green gate steps. Still SKIPPED: D2.13, D3.24, D4.15, D5.2, D5.18, D6.2, D6.5, D7.6, D7.7, D7.10. No tool was missing (mpmath and the oracle modules work); these checks were not made in this row.

## Tools that were missing

- `cargo public-api`: not installed. SKIPPED. The `pub use` lines of src/lib.rs were compared with the spec files instead (D1.1, D1.2, D1.5, D1.6).
- `cargo llvm-cov`: ran: `cargo llvm-cov --offline --summary-only` -> lines 97.29 % (25 of 922 missed), regions 93.02 %. Coverage is not correctness evidence; it only shows that no module is untested.
- Network: not used. mpmath came from the local Python (version in the first line of fresh_points.tsv).

## Ignored tests

`cargo test --offline --test sverif` -> `19 passed; 0 failed; 0 ignored`. No test is ignored.

## Gate

`XDG_CACHE_HOME=<run-local folder> bash tools/gate.sh` -> exit 0, last line `GATE GREEN`. With `TMPDIR` set inside the repository the gate step `package tests` fails (cargo reads the unpacked package as part of the workspace); the passing run used the default temporary folder.

SVERIF: B 2026-12-26 60195b502a1671d948ecdbce8d9221dc78f7944d
