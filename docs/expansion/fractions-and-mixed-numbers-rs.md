# Fractions and mixed numbers (Rust)

Module `ricemath_numconv::fraction` (`src/fraction.rs` names the items; the code is in `src/fraction/exact.rs`). Later tasks for other languages read this page.

## Signatures

```text
decimal_text_to_fraction(text: &str) -> Result<(i128, u128), Error>
float_to_fraction_exact(x: f64) -> Result<(i128, u128), Error>
best_fraction(x: f64, max_denominator: u64) -> Result<(i128, u128), Error>
best_fraction_exact(num: i128, den: u128, max_denominator: u64) -> Result<(i128, u128), Error>
best_fraction_text(text: &str, max_denominator: u64) -> Result<(i128, u128), Error>
nearest_fraction_of(x: f64, denominator: u64) -> Result<(i128, i128, u128), Error>   // (whole, num, den)
nearest_fraction_error(x: f64, denominator: u64) -> Result<f64, Error>
write_mixed(num: i128, den: u128, out: &mut [u8]) -> Result<&str, Error>
write_fraction(num: i128, den: u128, out: &mut [u8]) -> Result<&str, Error>
parse_fraction(text: &str) -> Result<(i128, u128), Error>
is_terminating_decimal(den: u128) -> bool
decimal_digits_needed(den: u128) -> Result<u32, Error>
fraction_to_decimal_text(num: i128, den: u128, digits: u32, rounding: Rounding, out: &mut [u8]) -> Result<(&str, bool), Error>
write_feet_inches(total_inches: f64, denominator: u64, out: &mut [u8]) -> Result<&str, Error>
enum Rounding { HalfEven, HalfUp, TowardZero }
```

Results are in lowest terms with a denominator of at least 1. A value that does not fit gives `Overflow`.

## Notes on the work list

- No draft specs exist (`docs/sverif/` is not in this crate), so no name was merged.
- This crate has no `libm`, so a double is read bit by bit (`m * 2^e`) and every step uses integers.
- `denominator` and `max_denominator` are `u64` (not `u128`) so that the products of the exact tests stay in 256 bits.
- `nearest_fraction_of` gives `num` the sign of the value, so `-0.3` is `(0, -5, 16)`.
- `fraction_to_decimal_text` writes no sign for a result that rounds to zero. It gives `Overflow` for a denominator above `u128::MAX / 10`.
- `best_fraction` of a tiny or huge double (for example `1e-300`) gives `Overflow`, because its exact value does not fit.
- A tie in `best_fraction_exact` goes to the smaller denominator; the Python `limit_denominator` can choose the other one, so the test checks that the result is one of the nearest fractions.
- The code sits in `src/fraction/exact.rs`, below `src/fraction.rs`. The C, Python and wasm coverage checks read only `src/*.rs` and expect a binding for each public function there; this task may not change `capi/` or a language folder, so the later binding tasks move the functions up when they add the bindings. `tools/check_specs.py` lists `src/fraction/exact.rs`.

## Sources (`read: via`, this task)

- Theory of continued fractions, convergents and semiconvergents: formulas derived for this task text, no source read. The comparison rule `d (q0 + 2 k q1) < q1 n` was derived here from the tail `n/d` of the expansion.
- Python `fractions` and `decimal`: used only as the reference in `tools/oracle/gen_fraction.py` (read: via, this task); their source code was not read.

## Measured accuracy

All integer functions are exact: 1137 fixture rows agree with the reference, with no tolerance. `nearest_fraction_error` is a double: it agrees with the exact error to 1e-15 times `|x|` in the test.

## Left out, with the reason

- Repeating decimals: rejected by the owner on 2026-10-19.
- Versions with uncertainty (`_u`, `_propagate`) and `_f32`: the crate has none of them for any function, and a fraction of exact integers has no first-order uncertainty rule that is useful.
- C API and Python: done (see "Fractions in other languages" in `docs/pages/functions.md`). C#, Java, Perl, R, Fortran: done. MATLAB and Octave: `write_mixed` and `write_fraction` only. The Excel XLL: done (text results). Go, Ada, JavaScript (wasm) and the Excel add-in: done (see "Fractions in Go, Ada, JavaScript and the Excel add-in" in `docs/pages/functions.md`). The wasm and Excel tests need the wasm32 target, which the gate skips when it is missing.
