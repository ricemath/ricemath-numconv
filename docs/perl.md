# Perl library

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

This library turns whole numbers and fractions into text and text back into numbers. It writes Roman numerals, English number names, digits in many bases, and mixed numbers. The Perl modules `Math::RiceMath::Numconv` and `Math::RiceMath::Numconv::Fraction` call the C library with FFI::Platypus.

## Install

- Perl 5.20 or newer. The only run-time dependency is `FFI::Platypus` 2.00 or newer. The tests use `Test2::V0`.
- Use it from a clone of the repository.
- Build the C library: `cargo build --release -p ricemath-numconv-capi`.
- Set `RICEMATH_NUMCONV_LIB` to the path of `libricemath_numconv_capi.so` (`.dylib` on macOS). If you do not set it, the module looks in `target/release/` under the repository root.
- Run Perl with `-Iperl/lib`.

## Quick start

This code writes a Roman numeral. It shows the success path:

```perl
use Math::RiceMath::Numconv qw(write_roman);
print write_roman(1994), "\n";    # MCMXCIV
```

This code shows the error path. `parse_cardinal` refuses `banana`:

```perl
use Math::RiceMath::Numconv qw(parse_cardinal);
my $value = eval { parse_cardinal('banana') };
if ( ref $@ && $@->isa('Math::RiceMath::Numconv::Error::Invalid') ) {
    print $@->kind_name, "\n";    # invalid
}
```

This code uses the fraction module:

```perl
use Math::RiceMath::Numconv::Fraction qw(best_fraction write_mixed);
my $f = best_fraction( 3.141592653589793, 10 );    # { num => '22', den => '7' }
print write_mixed( 133, 26 ), "\n";                # 5 3/26
```

## Functions

In `Math::RiceMath::Numconv`, a 128-bit integer is a hash reference `{ high => ..., low => ... }`, as in the C header. `high` is signed for `i128` and unsigned for `u128`. A writer takes one more optional last argument: the size of the buffer in bytes (default 1024). A writer returns text. A parser returns a hash reference, or a number for `parse_roman`.

In `Math::RiceMath::Numconv::Fraction`, a whole-number argument is a Perl integer, a decimal string, or a `Math::BigInt`. A fraction result is `{ num => '...', den => '...' }` of decimal strings. Whole-number values have no unit; `write_feet_inches` takes inches.

| Function | Module | Arguments | Result |
| --- | --- | --- | --- |
| `write_roman` | `Numconv` | number 1 to 3999 | text |
| `parse_roman` | `Numconv` | text | number |
| `write_cardinal` | `Numconv` | i128 | text |
| `write_ordinal` | `Numconv` | u128 | text |
| `write_ordinal_number` | `Numconv` | u128 | text |
| `parse_cardinal` | `Numconv` | text | i128 |
| `write_radix` | `Numconv` | i128, base | text |
| `parse_radix` | `Numconv` | text, base | i128 |
| `write_negative_radix` | `Numconv` | i128, base | text |
| `parse_negative_radix` | `Numconv` | text, base | i128 |
| `write_balanced_ternary` | `Numconv` | i128 | text |
| `parse_balanced_ternary` | `Numconv` | text | i128 |
| `decimal_text_to_fraction` | `Numconv::Fraction` | text | `{ num, den }` |
| `float_to_fraction_exact` | `Numconv::Fraction` | double | `{ num, den }` |
| `best_fraction` | `Numconv::Fraction` | double, max_denominator | `{ num, den }` |
| `best_fraction_exact` | `Numconv::Fraction` | num, den, max_denominator | `{ num, den }` |
| `best_fraction_text` | `Numconv::Fraction` | text, max_denominator | `{ num, den }` |
| `nearest_fraction_of` | `Numconv::Fraction` | double, denominator | `{ whole, num, den }` |
| `nearest_fraction_error` | `Numconv::Fraction` | double, denominator | double |
| `write_mixed` | `Numconv::Fraction` | num, den [, size] | text |
| `write_fraction` | `Numconv::Fraction` | num, den [, size] | text |
| `parse_fraction` | `Numconv::Fraction` | text | `{ num, den }` |
| `is_terminating_decimal` | `Numconv::Fraction` | den | 1 or 0 |
| `decimal_digits_needed` | `Numconv::Fraction` | den | integer |
| `fraction_to_decimal_text` | `Numconv::Fraction` | num, den, digits [, rounding, size] | `(text, exact)` |
| `write_feet_inches` | `Numconv::Fraction` | total_inches, denominator [, size] | text |

### `write_roman`

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Call:** `write_roman($value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$value` | integer | none | The number | 1 to 3999 |

**Result:** text.

**Errors:** `Error::Invalid` if the number is out of range (use 1 to 3999).

**Example:** `write_roman(1994)` prints `MCMXCIV`.

**Method:** The C function `rm_numconv_write_roman`.

### `parse_roman`

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Call:** `parse_roman($text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$text` | string | none | A Roman numeral | Standard form, upper case |

**Result:** a number from 1 to 3999.

**Errors:** `Error::Invalid` if the text is not in the standard form (for example `IIII`; write `IV`).

**Example:** `parse_roman('MCMXCIV')` gives `1994`.

**Method:** The C function `rm_numconv_parse_roman`.

### `write_cardinal`

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Call:** `write_cardinal($value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$value` | i128 | none | The number | 128 signed bits |

**Result:** text.

**Errors:** `Error::Length` if the buffer is too small (give a larger last argument).

**Example:** `write_cardinal( { high => 0, low => 21 } )` prints `twenty-one`.

**Method:** The C function `rm_numconv_write_cardinal`.

### `write_ordinal`

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Call:** `write_ordinal($value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$value` | u128 | none | The position | 128 unsigned bits |

**Result:** text.

**Errors:** `Error::Length` if the buffer is too small.

**Example:** `write_ordinal( { high => 0, low => 21 } )` prints `twenty-first`.

**Method:** The C function `rm_numconv_write_ordinal`.

### `write_ordinal_number`

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Call:** `write_ordinal_number($value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$value` | u128 | none | The position | 128 unsigned bits |

**Result:** text.

**Errors:** `Error::Length` if the buffer is too small.

**Example:** `write_ordinal_number( { high => 0, low => 22 } )` prints `22nd`.

**Method:** The C function `rm_numconv_write_ordinal_number`.

### `parse_cardinal`

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Call:** `parse_cardinal($text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$text` | string | none | English number words | The form that `write_cardinal` writes |

**Result:** a hash reference. `parse_cardinal('minus one')` gives `{ high => -1, low => 18446744073709551615 }`.

**Errors:** `Error::Invalid` if the text is not a number name (use the form of `write_cardinal`). `Error::Overflow` if the value does not fit in 128 bits (use a smaller number).

**Example:** `parse_cardinal('twenty-one')` gives `{ high => 0, low => 21 }`.

**Method:** The C function `rm_numconv_parse_cardinal`.

### `write_radix`

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Call:** `write_radix($value, $base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$value` | i128 | none | The number | 128 signed bits |
| `$base` | integer | none | The base | 2 to 36 |

**Result:** text.

**Errors:** `Error::Invalid` if the base is out of range (use 2 to 36). `Error::Length` if the buffer is too small (give a larger last argument).

**Example:** `write_radix( { high => 0, low => 255 }, 16 )` prints `ff`.

**Method:** The C function `rm_numconv_write_radix`.

### `parse_radix`

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Call:** `parse_radix($text, $base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$text` | string | none | The digits, with an optional minus sign | Digits of the base |
| `$base` | integer | none | The base | 2 to 36 |

**Result:** a hash reference.

**Errors:** `Error::Invalid` for a wrong digit or base (use valid digits). `Error::Overflow` if the value is too large (use a smaller number).

**Example:** `parse_radix('ff', 16)` gives `{ high => 0, low => 255 }`.

**Method:** The C function `rm_numconv_parse_radix`.

### `write_negative_radix`

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Call:** `write_negative_radix($value, $base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$value` | i128 | none | The number | 128 signed bits |
| `$base` | integer | none | The size of the base (2 means base -2) | 2 to 36 |

**Result:** text.

**Errors:** `Error::Invalid` if the base is out of range. `Error::Length` if the buffer is too small.

**Example:** `write_negative_radix( { high => 0, low => 6 }, 2 )` prints `11010`.

**Method:** The C function `rm_numconv_write_negative_radix`.

### `parse_negative_radix`

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Call:** `parse_negative_radix($text, $base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$text` | string | none | The digits | Digits of the base |
| `$base` | integer | none | The size of the base | 2 to 36 |

**Result:** a hash reference.

**Errors:** `Error::Invalid` for a wrong digit or base. `Error::Overflow` if the value is too large.

**Example:** `parse_negative_radix('11010', 2)` gives `{ high => 0, low => 6 }`.

**Method:** The C function `rm_numconv_parse_negative_radix`.

### `write_balanced_ternary`

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Call:** `write_balanced_ternary($value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$value` | i128 | none | The number | 128 signed bits |

**Result:** text.

**Errors:** `Error::Length` if the buffer is too small.

**Example:** `write_balanced_ternary( { high => 0, low => 5 } )` prints `+--`.

**Method:** The C function `rm_numconv_write_balanced_ternary`.

### `parse_balanced_ternary`

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Call:** `parse_balanced_ternary($text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$text` | string | none | Digits `-`, `0`, `+` | Only these digits |

**Result:** a hash reference.

**Errors:** `Error::Invalid` for a wrong digit. `Error::Overflow` if the value is too large.

**Example:** `parse_balanced_ternary('+--')` gives `{ high => 0, low => 5 }`.

**Method:** The C function `rm_numconv_parse_balanced_ternary`.

### `decimal_text_to_fraction`

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Call:** `Math::RiceMath::Numconv::Fraction::decimal_text_to_fraction($text)`

**Inputs:** `$text` (string, no unit, decimal number with optional sign, point, and exponent).

**Result:** `{ num => '...', den => '...' }` of decimal strings in lowest terms.

**Errors:** `Error::Invalid` for invalid text; `Error::Overflow` if the reduced fraction does not fit.

### `float_to_fraction_exact`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Call:** `Math::RiceMath::Numconv::Fraction::float_to_fraction_exact($x)`

**Inputs:** `$x` (double, no unit, finite).

**Result:** `{ num => '...', den => '...' }` in lowest terms.

**Errors:** `Error::Invalid` for NaN or infinity; `Error::Overflow`.

### `best_fraction`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Call:** `Math::RiceMath::Numconv::Fraction::best_fraction($x, $max_denominator)`

**Inputs:** `$x` (double, no unit, finite), `$max_denominator` (unsigned 64-bit integer, no unit, at least 1).

**Result:** `{ num => '...', den => '...' }` in lowest terms.

**Errors:** `Error::Invalid`; `Error::Overflow`.

### `best_fraction_exact`

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Call:** `Math::RiceMath::Numconv::Fraction::best_fraction_exact($num, $den, $max_denominator)`

**Inputs:** `$num` (integer, string, or `Math::BigInt`, signed 128-bit, no unit), `$den` (unsigned 128-bit, at least 1, no unit), `$max_denominator` (unsigned 64-bit, at least 1, no unit).

**Result:** `{ num => '...', den => '...' }` in lowest terms.

**Errors:** `Error::Invalid`; `Error::Overflow`.

### `best_fraction_text`

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Call:** `Math::RiceMath::Numconv::Fraction::best_fraction_text($text, $max_denominator)`

**Inputs:** `$text` (string, no unit, decimal text), `$max_denominator` (unsigned 64-bit, at least 1, no unit).

**Result:** `{ num => '...', den => '...' }` in lowest terms.

**Errors:** `Error::Invalid`; `Error::Overflow`.

### `nearest_fraction_of`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Call:** `Math::RiceMath::Numconv::Fraction::nearest_fraction_of($x, $denominator)`

**Inputs:** `$x` (double, no unit, finite), `$denominator` (unsigned 64-bit, at least 1, no unit).

**Result:** `{ whole => '...', num => '...', den => '...' }` of decimal strings.

**Errors:** `Error::Invalid`; `Error::Overflow`.

### `nearest_fraction_error`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Call:** `Math::RiceMath::Numconv::Fraction::nearest_fraction_error($x, $denominator)`

**Inputs:** `$x` (double, no unit, finite), `$denominator` (unsigned 64-bit, at least 1, no unit).

**Result:** double, signed rounding error.

**Errors:** Same as `nearest_fraction_of`.

### `write_mixed`

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Call:** `Math::RiceMath::Numconv::Fraction::write_mixed($num, $den [, $size])`

**Inputs:** `$num` (signed 128-bit, no unit), `$den` (unsigned 128-bit, at least 1, no unit), optional `$size` (buffer bytes, default 1024).

**Result:** UTF-8 string.

**Errors:** `Error::Invalid` (`$den` is 0 or not a whole number); `Error::Length`.

### `write_fraction`

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Call:** `Math::RiceMath::Numconv::Fraction::write_fraction($num, $den [, $size])`

**Inputs:** `$num` (signed 128-bit, no unit), `$den` (unsigned 128-bit, at least 1, no unit), optional `$size` (buffer bytes, default 1024).

**Result:** UTF-8 string.

**Errors:** `Error::Invalid`; `Error::Length`.

### `parse_fraction`

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Call:** `Math::RiceMath::Numconv::Fraction::parse_fraction($text)`

**Inputs:** `$text` (UTF-8 string, no unit).

**Result:** `{ num => '...', den => '...' }` in lowest terms.

**Errors:** `Error::Invalid`; `Error::Overflow`.

### `is_terminating_decimal`

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Call:** `Math::RiceMath::Numconv::Fraction::is_terminating_decimal($den)`

**Inputs:** `$den` (unsigned 128-bit, no unit, reduced denominator).

**Result:** `1` (true) or `0` (false).

**Errors:** `Error::Invalid` if `$den` is not a whole number.

### `decimal_digits_needed`

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Call:** `Math::RiceMath::Numconv::Fraction::decimal_digits_needed($den)`

**Inputs:** `$den` (unsigned 128-bit, no unit, reduced denominator).

**Result:** integer count of decimal places.

**Errors:** `Error::Invalid` if `$den` is 0 or has a prime factor other than 2 and 5.

### `fraction_to_decimal_text`

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Call:** `Math::RiceMath::Numconv::Fraction::fraction_to_decimal_text($num, $den, $digits [, $rounding, $size])`

**Inputs:** `$num` (signed 128-bit, no unit), `$den` (unsigned 128-bit, at least 1, no unit), `$digits` (integer 0 to 100, no unit), optional `$rounding` (`'half-even'`, `'half-up'`, or `'toward-zero'`, default `'half-even'`), optional `$size` (buffer bytes, default 1024).

**Result:** `($text, $exact)` where `$exact` is `1` or `0`.

**Errors:** `Error::Invalid`; `Error::Overflow`; `Error::Length`.

### `write_feet_inches`

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Call:** `Math::RiceMath::Numconv::Fraction::write_feet_inches($total_inches, $denominator [, $size])`

**Inputs:** `$total_inches` (double, unit: inches, finite), `$denominator` (unsigned 64-bit, at least 1, no unit), optional `$size` (buffer bytes, default 1024).

**Result:** UTF-8 string.

**Errors:** `Error::Invalid`; `Error::Overflow`; `Error::Length`.

## Errors

A failed call dies with an object. All classes are under `Math::RiceMath::Numconv::Error` and have the base class `Math::RiceMath::Numconv::Error`.

| Class | Cause |
| --- | --- |
| `Error::Invalid` | The input is not valid |
| `Error::Length` | The buffer is too small |
| `Error::Overflow` | The value does not fit |
| `Error::Null` | A pointer was null |
| `Error::Internal` | An internal fault |
| `Error::LibraryNotFound` | The C library file is missing |

Methods: `status`, `kind`, `kind_name`, `field`, `reason`, `expected`, `found`, `message`. The object gives its message when you print it.

## Number types

A 128-bit integer is `{ high => H, low => L }`. `low` is an unsigned 64-bit number. `high` is the upper 64 bits. For -1, `high` is `-1` and `low` is `18446744073709551615`.

## Accuracy

The Perl module gives the same bits, codes and detail fields as the Rust code. A test replays every fixture row.

## Example

The script `perl/examples/example.pl`:

```perl
package main;

use strict;
use warnings;
use Math::RiceMath::Numconv qw(
    write_roman parse_roman write_cardinal write_ordinal_number
    write_radix parse_cardinal
);

sub num { my ($low) = @_; return { high => 0, low => $low }; }

print 'roman: ', write_roman(1994),               "\n";
print 'year: ',  parse_roman('MCMXCIV'),          "\n";
print 'words: ', write_cardinal( num(21) ),       "\n";
print 'place: ', write_ordinal_number( num(22) ), "\n";
print 'hex: ',   write_radix( num(255), 16 ),     "\n";

my $value = eval { parse_cardinal('banana') };
my $err   = $@;
if ( !defined $value && ref $err && $err->isa('Math::RiceMath::Numconv::Error::Invalid') ) {
    print 'error: ', $err->kind_name, ' status ', $err->status, "\n";
}

1;
```

<!-- expected output of perl/examples/example.pl -->

```text
roman: MCMXCIV
year: 1994
words: twenty-one
place: 22nd
hex: ff
error: invalid status 1
```

## Release notes

Parts 1 to 4 of the Perl binding are done, plus `Math::RiceMath::Numconv::Fraction` with all 14 fraction functions. The version is `0.1.0`.

## Help

Run `perldoc Math::RiceMath::Numconv` and `perldoc Math::RiceMath::Numconv::Fraction`. Report a fault with the input and the error text.

## Technical notes

The gate runs `perl -c`, `podchecker`, `perlcritic` (severity 3), `perltidy` and `prove -r perl/t`. A lint exception has the form `## no critic (Policy::Name) -- reason`. The test `perl/t/20-docs.t` keeps this page equal to the example. The test `perl/t/21-dist.t` builds the dist in a temporary copy.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
