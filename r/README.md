# rmathnumconv

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, and digits in many bases.
All values and bases have no units.


## Install

Build from a source checkout. Rust, Cargo, R and a C compiler are required.
Run these commands at the root of the checkout. The build uses no network.

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
NUMCONV_ROOT="$PWD" R CMD INSTALL r
```

The package links the C library from `capi/` into its R library.
The installed package needs R. It does not need Rust or the source checkout.
This build uses the Unix C toolchain.

## Example

```r
library(rmathnumconv)
write_cardinal(42)
# [1] "forty-two"
parse_radix("ff", 16)
# [1] "255"
```

## Inputs and results

Each call takes one value or one text string.
Use decimal strings for large integers. R numbers are accepted only when they
are whole, finite, and between -(2^53 - 1) and 2^53 - 1.
Signed inputs range from -2^127 to 2^127 - 1.
Unsigned inputs range from 0 to 2^128 - 1.
Write functions return one text string. Parse functions return decimal strings,
so that no digits are lost. `parse_roman` returns an R integer.
`base` is a whole R number from 2 to 36.
The package manages all C buffers.

## Errors

A bad input raises an R error. Catch it with `tryCatch`.
C error messages give the status name, status number, argument and reason.
Input checks in R name the bad argument.
An `overflow` means that the result does not fit the integer range.

```r
tryCatch(parse_radix("2", 2), error = function(e) conditionMessage(e))
```

The message starts with `invalid (1): text:` and explains the bad digit.
The R session continues after a caught error.

## Functions

### `write_roman(value)`

Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

Inputs: `value` is a whole number from 1 to 3999, as decimal text or an exact small R number.

Result: One text string. Inputs and results have no units.

### `write_cardinal(value)`

Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

Inputs: `value` is a signed 128-bit whole number, as decimal text or an exact small R number.

Result: One text string. Inputs and results have no units.

### `write_ordinal(value)`

Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

Inputs: `value` is an unsigned 128-bit whole number, as decimal text or an exact small R number.

Result: One text string. Inputs and results have no units.

### `write_ordinal_number(value)`

Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

Inputs: `value` is an unsigned 128-bit whole number, as decimal text or an exact small R number.

Result: One text string. Inputs and results have no units.

### `write_radix(value, base)`

Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

Inputs: `value` is a signed 128-bit whole number, as decimal text or an exact small R number. `base` is a whole number from 2 to 36.

Result: One text string. Inputs and results have no units.

### `write_negative_radix(value, base)`

Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

Inputs: `value` is a signed 128-bit whole number, as decimal text or an exact small R number. `base` is a whole number from 2 to 36. The actual base is minus `base`.

Result: One text string. Inputs and results have no units.

### `write_balanced_ternary(value)`

Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

Inputs: `value` is a signed 128-bit whole number, as decimal text or an exact small R number.

Result: One text string. Inputs and results have no units.

### `parse_roman(text)`

Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

Inputs: `text` is one string in the form described above.

Result: One R integer from 1 to 3999. Inputs and results have no units.

### `parse_cardinal(text)`

Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

Inputs: `text` is one string in the form described above.

Result: One signed 128-bit value as decimal text. Inputs and results have no units.

### `parse_radix(text, base)`

Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

Inputs: `text` is one string in the form described above. `base` is a whole number from 2 to 36.

Result: One signed 128-bit value as decimal text. Inputs and results have no units.

### `parse_negative_radix(text, base)`

Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

Inputs: `text` is one string in the form described above. `base` is a whole number from 2 to 36. The actual base is minus `base`.

Result: One signed 128-bit value as decimal text. Inputs and results have no units.

### `parse_balanced_ternary(text)`

Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

Inputs: `text` is one string in the form described above.

Result: One signed 128-bit value as decimal text. Inputs and results have no units.

## Release notes

Version 0.1.0 adds all 12 functions from the C header.
It keeps the full 128-bit integer range and reports errors to R.
English only. No currency.

## Fractions

R has no 128-bit integer. A fraction result is a named character vector `c(numerator = , denominator = )` of decimal text. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1. A larger value gives an R error that starts with `overflow`. A 128-bit or 64-bit input is decimal text or an exact small number. There is no `float` form, because Rust has none. The plain call comes first:

```r
best_fraction(3.141592653589793, 10)
#> numerator denominator
#>      "22"         "7"
```

Functions: `decimal_text_to_fraction`, `float_to_fraction_exact`, `best_fraction`, `best_fraction_exact`, `best_fraction_text`, `nearest_fraction_of` (gives `whole`, `numerator`, `denominator`, not reduced), `nearest_fraction_error`, `write_mixed`, `write_fraction`, `parse_fraction`, `is_terminating_decimal`, `decimal_digits_needed`, `fraction_to_decimal_text` (gives a list with `text` and `exact`; `rounding` is `"half-even"`, `"half-up"` or `"toward-zero"`) and `write_feet_inches`. Each has a help page with an example.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/r)

## Technical notes

The gate runs the examples in the help pages.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
