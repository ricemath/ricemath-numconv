# Perl library

**Languages:** [C](c-api.md) | [Go](go.md) | Perl

This library turns whole numbers into text and text back into whole numbers. It writes Roman numerals, English number names, and digits in many bases. The Perl module `Math::RiceMath::Numconv` calls the C library with FFI::Platypus.

## Install

- Perl 5.20 or newer. The only run-time dependency is `FFI::Platypus` 2.00 or newer. The tests use `Test2::V0`.
- The module is not on CPAN. Use it from a clone of the repository.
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

## Functions

A 128-bit integer is a hash reference `{ high => ..., low => ... }`, as in the C header. `high` is signed for `i128` and unsigned for `u128`. A writer takes one more optional last argument: the size of the buffer in bytes (default 1024). A writer returns text. A parser returns a hash reference, or a number for `parse_roman`. No value has a unit: all values are pure numbers.

| Function | Arguments | Result |
| --- | --- | --- |
| `parse_cardinal` | text | i128 |
| `write_radix` | i128, base | text |
| `parse_radix` | text, base | i128 |
| `write_negative_radix` | i128, base | text |
| `parse_negative_radix` | text, base | i128 |
| `write_balanced_ternary` | i128 | text |
| `parse_balanced_ternary` | text | i128 |
| `write_roman` | number 1 to 3999 | text |
| `parse_roman` | text | number |
| `write_cardinal` | i128 | text |
| `write_ordinal` | u128 | text |
| `write_ordinal_number` | u128 | text |

### `parse_cardinal`

**In plain words:** Reads English number words and gives the number.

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

**In plain words:** Writes a number in a base from 2 to 36.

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

**In plain words:** Reads digits in a base from 2 to 36.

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

**In plain words:** Writes a number in a negative base, for example base -2.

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

**In plain words:** Reads digits in a negative base.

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

**In plain words:** Writes a number in base 3 with the digits `-`, `0` and `+`.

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

**In plain words:** Reads balanced ternary text.

**Call:** `parse_balanced_ternary($text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$text` | string | none | Digits `-`, `0`, `+` | Only these digits |

**Result:** a hash reference.

**Errors:** `Error::Invalid` for a wrong digit. `Error::Overflow` if the value is too large.

**Example:** `parse_balanced_ternary('+--')` gives `{ high => 0, low => 5 }`.

**Method:** The C function `rm_numconv_parse_balanced_ternary`.

### `write_roman`

**In plain words:** Writes a number as a Roman numeral.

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

**In plain words:** Reads a Roman numeral.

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

**In plain words:** Spells a number in English.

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

**In plain words:** Spells a position in English.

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

**In plain words:** Writes a position in short form.

**Call:** `write_ordinal_number($value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `$value` | u128 | none | The position | 128 unsigned bits |

**Result:** text.

**Errors:** `Error::Length` if the buffer is too small.

**Example:** `write_ordinal_number( { high => 0, low => 22 } )` prints `22nd`.

**Method:** The C function `rm_numconv_write_ordinal_number`.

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

Parts 1 to 4 of the Perl binding are done. The version is `0.0.0`. The module is not on CPAN.

## Help

Run `perldoc Math::RiceMath::Numconv`. Report a fault with the input and the error text.

## Technical notes

The gate runs `perl -c`, `podchecker`, `perlcritic` (severity 3), `perltidy` and `prove -r perl/t`. A lint exception has the form `## no critic (Policy::Name) -- reason`. The test `perl/t/20-docs.t` keeps this page equal to the example. The test `perl/t/21-dist.t` builds the dist in a temporary copy.

---

https://justanyone.com

<!-- user-page -->
