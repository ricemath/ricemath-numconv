# ricemath-numconv

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

This library turns whole numbers into text and text back into whole numbers. It writes Roman numerals, English number names, and digits in many bases. It is `no_std` and does not allocate.

**What you can do with it:**

- Write a year as a Roman numeral, and read one back: `write_roman`, `parse_roman`.
- Spell a number in English: `write_cardinal`. Read it back: `parse_cardinal`.
- Spell a position ("twenty-first") or write it short ("21st"): `write_ordinal`, `write_ordinal_number`.
- Convert a number to binary, octal, hexadecimal or any base from 2 to 36, and back: `write_radix`, `parse_radix`.
- Use base -2 and balanced ternary: `write_negative_radix`, `parse_negative_radix`, `write_balanced_ternary`, `parse_balanced_ternary`.

See [the functions page](docs/pages/functions.md) for each function, with inputs, results, errors, drawings and links.

## Status

Started. Nothing is published. `PLAN.md` lists the functions that follow.

## Example

```rust
use ricemath_numconv::roman::{parse_roman, write_roman};
let mut out = String::new();
write_roman(1994, &mut out).unwrap();
assert_eq!(out, "MCMXCIV");
assert_eq!(parse_roman("MCMXCIV"), Ok(1994));
```

## Functions

- `roman::{write_roman, parse_roman}`
- `parse::parse_cardinal`
- `radix::{write_radix, parse_radix, write_negative_radix, parse_negative_radix, write_balanced_ternary, parse_balanced_ternary}`
- `fraction::{decimal_text_to_fraction, float_to_fraction_exact, best_fraction, best_fraction_exact, best_fraction_text, nearest_fraction_of, nearest_fraction_error, write_mixed, write_fraction, parse_fraction, is_terminating_decimal, decimal_digits_needed, fraction_to_decimal_text, write_feet_inches}`
- `words::{write_cardinal, write_ordinal, write_ordinal_number}`

## C library

The workspace includes a static and shared C library. See [the C API](docs/c-api.md) for the header, build steps, functions, and a complete example.

A pure Go port of every function is in `go/` (package `numconv`, standard library only); see [docs/go.md](docs/go.md).

A native Ada 2022 port of every function is in `ada/` (Alire crate `ricemath_numconv`); see [docs/ada.md](docs/ada.md).
- [Excel add-in](docs/excel.md)
- MATLAB and Octave functions (`ricemath.numconv`): see [docs/matlab.md](docs/matlab.md).
- [Excel XLL](docs/excel-xll.md)

The Perl module `Math::RiceMath::Numconv` in `perl/` calls the C library with FFI::Platypus; see [docs/perl.md](docs/perl.md).

## WebAssembly package

The `wasm/` crate builds for `wasm32-unknown-unknown` without wasm-bindgen. `wasm/js/` has the ES module, its types and `package.json` for `@ricemath/numconv`. See [its page](wasm/js/README.md).

## Python package

`python/` has `pyrmathnumconv` for Python 3.10 or later. It calls the C library with
ctypes and bundles it in a wheel. It has no Python dependencies.
See [the Python page](python/README.md) for installation, functions and errors.

## Limits

English only. No currency, no fractions, no other language. Repeating decimals are out (rejected in the 2026-10-19 survey).

Sources and methods: 15 of 26 public functions have a complete source or method; see [the bibliography](docs/pages/bibliography.md) and [the gaps](docs/missing-citations.txt).

## Licence

MIT OR Apache-2.0. See `PROVENANCE.md` for the sources.

## Release notes

There is no release yet. Each change is in the [change log](https://github.com/ricemath/ricemath-numconv/blob/main/CHANGELOG.md).

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
