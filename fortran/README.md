# ricemath-numconv for Fortran

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, and digits in many bases.
All values and bases have no units.


## Install

Build from a source checkout. Rust, Cargo, gfortran and fpm are required.
Run these commands at the root of the checkout. The build uses no network.

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
cd fortran
fpm test --link-flag "-L$OLDPWD/target/release"
```

The package is an `iso_c_binding` module named `ricemath_numconv`.
It links the C library from `capi/`. Add the same `--link-flag` to `fpm build` and `fpm run`.

## Example

```fortran
program roman
  use ricemath_numconv
  implicit none
  character(len=:), allocatable :: text
  integer :: status
  integer(nc_i128) :: value

  call numconv_write_roman(2026, text, status)
  print '(a)', text
  call numconv_write_cardinal(-121_nc_i128, text, status)
  print '(a)', text
  call numconv_write_radix(255_nc_i128, 16, text, status)
  print '(a)', text
  call numconv_parse_radix("ff", 16, value, status)
  print '(i0)', value
end program roman
```

Output:

```text
MMXXVI
minus one hundred twenty-one
ff
255
```

## Errors

Each routine has an `integer` argument `status`. `NC_OK` (0) means success.
A bad input gives a status that is not `NC_OK`, and the program continues.
The statuses are `NC_INVALID` (1), `NC_LENGTH` (2), `NC_OVERFLOW` (3),
`NC_NULL` (4) and `NC_INTERNAL` (5).
Add the optional last argument `message` to get a text such as
`invalid (1): text: ...` with the argument and the reason.
After an error the text result is empty.

## Inputs and results

Whole numbers use `integer(nc_i128)`. This is a 128-bit integer of gfortran.
It holds -2^127 to 2^127 - 1. Ordinal routines take 0 and up.
`base` is a default `integer` from 2 to 36.
Write routines return an allocatable `character(len=:)` text.
Parse routines return the value in a `value` argument.
`numconv_parse_roman` returns a default `integer`.

## Functions

### `numconv_write_roman(value, text, status [, message])`

Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

Inputs: `value` is a default `integer` from 1 to 3999.

Result: `text`, one text string. Inputs and results have no units.

### `numconv_write_cardinal(value, text, status [, message])`

Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

Inputs: `value` is a signed 128-bit whole number.

Result: `text`, one text string. Inputs and results have no units.

### `numconv_write_ordinal(value, text, status [, message])`

Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

Inputs: `value` is a whole number from 0 up.

Result: `text`, one text string. Inputs and results have no units.

### `numconv_write_ordinal_number(value, text, status [, message])`

Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

Inputs: `value` is a whole number from 0 up.

Result: `text`, one text string. Inputs and results have no units.

### `numconv_write_radix(value, base, text, status [, message])`

Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

Inputs: `value` is a signed 128-bit whole number. `base` is a whole number from 2 to 36.

Result: `text`, one text string. Inputs and results have no units.

### `numconv_write_negative_radix(value, base, text, status [, message])`

Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

Inputs: `value` is a signed 128-bit whole number. `base` is a whole number from 2 to 36. The actual base is minus `base`.

Result: `text`, one text string. Inputs and results have no units.

### `numconv_write_balanced_ternary(value, text, status [, message])`

Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

Inputs: `value` is a signed 128-bit whole number.

Result: `text`, one text string. Inputs and results have no units.

### `numconv_parse_roman(text, value, status [, message])`

Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

Inputs: `text` is one string in the form described above.

Result: `value`, a default `integer` from 1 to 3999. Inputs and results have no units.

### `numconv_parse_cardinal(text, value, status [, message])`

Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `numconv_write_cardinal` wrote.

Inputs: `text` is one string in the form described above.

Result: `value`, a signed 128-bit whole number. Inputs and results have no units.

### `numconv_parse_radix(text, base, value, status [, message])`

Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

Inputs: `text` is one string in the form described above. `base` is a whole number from 2 to 36.

Result: `value`, a signed 128-bit whole number. Inputs and results have no units.

### `numconv_parse_negative_radix(text, base, value, status [, message])`

Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

Inputs: `text` is one string in the form described above. `base` is a whole number from 2 to 36. The actual base is minus `base`.

Result: `value`, a signed 128-bit whole number. Inputs and results have no units.

### `numconv_parse_balanced_ternary(text, value, status [, message])`

Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

Inputs: `text` is one string in the form described above.

Result: `value`, a signed 128-bit whole number. Inputs and results have no units.

## Fractions

The 14 fraction functions are subroutines with `status` and an optional `message`, like the others. A fraction is two `integer(nc_i128)` values, `num` and `den`, in lowest terms. Fortran has no unsigned 128-bit integer, so the largest denominator is 2**127 - 1 (the C library allows 2**128 - 1); a larger result gives `NC_OVERFLOW`. A limit or a denominator of 64 bits is `integer(c_int64_t)`, so it is at most 2**63 - 1. There is no `real(c_float)` form, because Rust has none. The plain call comes first:

```fortran
call numconv_best_fraction(3.141592653589793_c_double, 10_c_int64_t, num, den, status)
! num = 22, den = 7
```

| Subroutine | Arguments and result |
|---|---|
| `numconv_decimal_text_to_fraction(text, num, den, status [, message])` | Exact fraction of a decimal text such as `1.50`. |
| `numconv_float_to_fraction_exact(x, num, den, status [, message])` | Exact fraction of a `real(c_double)`. |
| `numconv_best_fraction(x, max_denominator, num, den, status [, message])` | Nearest fraction with a denominator of at most `max_denominator`. |
| `numconv_best_fraction_exact(numerator, denominator, max_denominator, num, den, status [, message])` | The same for an exact fraction. |
| `numconv_best_fraction_text(text, max_denominator, num, den, status [, message])` | The same for a decimal text. |
| `numconv_nearest_fraction_of(x, denominator, whole, num, den, status [, message])` | Whole part and fraction at a fixed denominator. Not reduced. |
| `numconv_nearest_fraction_error(x, denominator, error, status [, message])` | Signed error, a `real(c_double)`, of that fraction. |
| `numconv_write_mixed(numerator, denominator, text, status [, message])` | Mixed number such as `133 15/26`. |
| `numconv_write_fraction(numerator, denominator, text, status [, message])` | Fraction such as `37/16`. |
| `numconv_parse_fraction(text, num, den, status [, message])` | Reads `37/16` or `2 5/16`. |
| `numconv_is_terminating_decimal(denominator, terminating, status [, message])` | `terminating` is a `logical`. |
| `numconv_decimal_digits_needed(denominator, digits, status [, message])` | Digits of a finite decimal form, an `integer`. |
| `numconv_fraction_to_decimal_text(numerator, denominator, digits, rounding, text, exact, status [, message])` | `rounding` is `NC_HALF_EVEN`, `NC_HALF_UP` or `NC_TOWARD_ZERO`. `exact` is a `logical`. |
| `numconv_write_feet_inches(total_inches, denominator, text, status [, message])` | Text such as `5' 3 7/16"`. |

## Release notes

Version 0.1.0 adds all 26 functions from the C header.
It keeps the 128-bit signed range and reports errors with a status.
English only. No currency.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/fortran)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
