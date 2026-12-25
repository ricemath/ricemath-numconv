# PLAN: ricemath-numconv

Status: seeded. The seed holds the error type, `roman::{write_roman, parse_roman}`, the fixtures of every planned function and
the gate. The other functions come row by row. The crate is public with version 0.1.0.

Numbers as text and back: Roman numerals, English words for cardinal and ordinal numbers, and digits in any base from 2 to 36, in a negative base and in balanced ternary. no_std, no allocation.

## Functions

- `roman`: write_roman, parse_roman (seed)
- `words`: write_cardinal(value: i128, out), write_ordinal(value: u128, out), write_ordinal_number(value: u128, out) ("21st")
- `parse`: parse_cardinal(text) -> i128 (the exact form that write_cardinal gives; "and" is not accepted)
- `fraction`: decimal and double to exact fraction, best_fraction, mixed numbers, decimal text of a fraction, feet and inches (see docs/expansion/fractions-and-mixed-numbers-rs.md)
- `radix`: write_radix(value: i128, base: u32, out), parse_radix(text, base) -> i128, write_negative_radix(value: i128, base: u32, out) (base -2 to -36, given as its size), parse_negative_radix(text, base) -> i128, write_balanced_ternary(value: i128, out) (signs - 0 +), parse_balanced_ternary(text) -> i128

Signatures are the short form: a function that can fail gives `Result<_, Error>`, `out` and `work` or
`scratch` are slices of the caller, and a float function is generic over the sealed trait `Float`.

## Limits of the scope

English only. No currency, no other language. Fractions are in `fraction`. Repeating decimals are out (rejected in the 2026-10-19 survey).

## Design

- `no_std` with no allocation: the caller gives each buffer. No `unsafe`. Dependency: none.
- An error names the argument and the rule. A function that returns an error leaves `out` unchanged where
  that costs nothing, and its doc comment says so.
- No function panics for any input. Integer results that do not fit give `Error::Overflow`.

## Fixtures

`tests/fixtures/values.tsv` has the columns function, args, error, value, scale. Arguments have a semicolon
between them, list items a comma, and lists of lists a vertical bar. The generator builds each text from tables of decimal digits and three-digit groups. The seed uses another method: greedy subtraction.

## Rows

1. `NUMCONV-WORDS`: English words for cardinal and ordinal numbers
2. `NUMCONV-PARSE-WORDS`: read English number words back to a number
3. `NUMCONV-RADIX`: digits in a base, in a negative base and in balanced ternary
4. The C library in `capi/`, then the wasm package in `wasm/`, then the Python package in `python/`.
