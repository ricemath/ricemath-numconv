# ricemath-numconv

**Languages:** [Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

This library turns whole numbers into text and text back into whole numbers. It writes Roman numerals, English number names, and digits in many bases. It is `no_std` and does not allocate.

**What you can do with it:**

- Write a year as a Roman numeral, and read one back: `write_roman`, `parse_roman`.
- Spell a number in English: `write_cardinal`. Read it back: `parse_cardinal`.
- Spell a position ("twenty-first") or write it short ("21st"): `write_ordinal`, `write_ordinal_number`.
- Convert a number to binary, octal, hexadecimal or any base from 2 to 36, and back: `write_radix`, `parse_radix`.
- Use base -2 and balanced ternary: `write_negative_radix`, `parse_negative_radix`, `write_balanced_ternary`, `parse_balanced_ternary`.
- Read decimal text or a double as an exact fraction: `decimal_text_to_fraction`, `float_to_fraction_exact`.
- Find the nearest fraction with a limited denominator: `best_fraction`, `best_fraction_exact`, `best_fraction_text`.
- Round to a fraction of a unit and find the error: `nearest_fraction_of`, `nearest_fraction_error`, `nearest_fraction_error_u` (measured input).
- Write and read fractions or mixed numbers: `write_fraction`, `parse_fraction`, `write_mixed`.
- Check decimal termination and count decimal places: `is_terminating_decimal`, `decimal_digits_needed`.
- Write a fraction as decimal text: `fraction_to_decimal_text`.
- Write a length in feet and inches: `write_feet_inches`.

## Install

```text
cargo add ricemath-numconv
```

For a system without the standard library, use this dependency line in `Cargo.toml`:

```toml
ricemath-numconv = { version = "0.1.0", default-features = false }
```

The `std` feature enables the `std` library; the crate does not use it internally. No other selectable features are defined.

There is no release yet. Until there is one, use the source folder of this repository.

## Quick start

```rust
use ricemath_numconv::roman::{parse_roman, write_roman};

fn main() {
    let mut out = String::new();
    write_roman(1994, &mut out).unwrap();
    println!("{out}");
    println!("{:?}", parse_roman("MCMXCIV"));
}
```

It prints:

```text
MCMXCIV
Ok(1994)
```

## Functions

See the [task guides](docs/guide/index.md) for complete Rust and Python examples.
For measured Rust inputs, see [numbers with an uncertainty](https://github.com/ricemath/ricemath-numconv/blob/main/docs/guide/numbers-with-an-uncertainty.md).

See [the functions page](docs/pages/functions.md) for each function, with inputs, results, errors, drawings and links.

## Number types

Each function `name` takes `f64`. The same function has more forms:

- `name_f32` takes `f32`. It calculates in `f64` and rounds the result one time.
- `name_u` takes measured numbers, that is, numbers with an uncertainty.
- `name_ratio` takes integers and exact ratios. A ratio is a pair `(numerator, denominator)`.

The `_ratio` form rounds each ratio to `f64` one time before it calculates. Its result is exact only when the
exact answer is the same fraction as the input. Otherwise the result is the nearest fraction that the function gives.

An integer of 64 bits that `f64` cannot hold is an error. The function does not round it. For example,
`9_007_199_254_740_993_i64` is refused, because `f64` has no such number.

The list of all forms is in [docs/number-forms.tsv](docs/number-forms.tsv). It has one line for each function.

Examples, one for each form:

```rust
use ricemath_numconv::fraction::{best_fraction, best_fraction_f32, best_fraction_ratio};

assert_eq!(best_fraction(0.375, 10)?, (3, 8));
assert_eq!(best_fraction_f32(0.375, 10)?, (3, 8));
assert_eq!(best_fraction_ratio((3_i64, 8_i64), 10)?, (3, 8));
# Ok::<(), ricemath_numconv::Error>(())
```

## Other languages

The language line above links to each language page. A static and shared C library is in `capi/`: see [the C API](docs/c-api.md). The WebAssembly package for `@ricemath/numconv` is in `wasm/js/`: see [its page](wasm/js/README.md). The Python package `pyrmathnumconv` is in `python/`: see [the Python page](python/README.md). The Go, Ada, Perl, MATLAB and Octave, Excel and Excel XLL pages are linked from the language line and from [the Go page](go/README.md), [the Ada page](docs/ada.md), [the Perl page](docs/perl.md), [the MATLAB page](docs/matlab.md), [the Excel page](docs/excel.md) and [the XLL page](docs/excel-xll.md).

## Limits

English only. No currency. Repeating decimals are not read.

## Release notes

There is no release yet. These changes are in the next one:

- Fractions: decimals to exact fractions and back, the best fraction with a limited denominator, mixed numbers, and tape-measure feet and inches.
- The fraction functions are in the C library, Python, Go, Ada, JavaScript, Excel, MATLAB and Octave, Perl, R, Fortran, COBOL, C#, Java and the Excel XLL.
- The full list of changes is in the [change log](https://github.com/ricemath/ricemath-numconv/blob/main/CHANGELOG.md).

The [bibliography](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/bibliography.md) names the source of each function.

## Licence

MIT OR Apache-2.0. See `PROVENANCE.md` for the sources.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->

The [C number types](docs/c-api.md#number-types) include generated float, integer
and signed-64 ratio forms. The shared list controls which forms exist.
