# ricemath-numconv for Fortran

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, and digits in many bases.
All values and bases have no units.

Languages: [Rust](../docs/pages/functions.md) | [C](../docs/c-api.md) | [Python](../python/README.md) | [R](../r/README.md) | Fortran | [C# and .NET](../csharp/README.md) | [COBOL](../cobol/README.md)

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

## Release notes

Version 0.1.0 adds all 12 functions from the C header.
It keeps the 128-bit signed range and reports errors with a status.
English only. No currency or fractions.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/fortran)

Copyright (c) 2026 Kevin J. Rice. MIT or Apache-2.0.

<!-- user-page -->
