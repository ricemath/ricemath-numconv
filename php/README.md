# numconv for PHP

**Languages:** [Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, digits in many bases, and fractions.
Most values and bases have no units. A call that has a unit says it in the table.

## Install

The package is `ricemath/numconv`, namespace `RiceMath\Numconv`. It needs PHP 8.2 or later and the FFI extension (`ext-ffi`). It calls the C library of this project. It has no other package.
The package is not on Packagist yet. Use the source:

1. Copy the `php/` folder of the checkout to your project.
2. Build the C library with cargo at the root of the checkout. The build uses no network.
3. Add the folder to your `composer.json` as a Composer path repository, or load the classes with `php/src/autoload.php`.

```sh
cargo build --release --offline --locked -p ricemath-numconv-capi
```

The build gives `target/release/libricemath_numconv_capi.so` (the name is different on macOS and Windows).
Copy this file to `php/lib/`, or set the environment variable `RICEMATH_NUMCONV_LIB` to its path.

```json
{
    "repositories": [{ "type": "path", "url": "php" }],
    "require": { "ricemath/numconv": "*" }
}
```

The library file is found in this order:

1. The file named by the environment variable `RICEMATH_NUMCONV_LIB`.
2. The file `php/lib/libricemath_numconv_capi.so` (or the name for your platform).
3. The system library search.

If no library loads, the exception names each place that it tried.

### FFI settings

The FFI extension must be on. The default value of `ffi.enable` is `preload`. It allows FFI in the command line, but for a web server only in preloaded scripts. For a web server do one of these:

- Set `ffi.enable=1` in `php.ini`. This lets every script use FFI.
- Or keep `ffi.enable=preload` and load the package in a preload script. Set `opcache.preload` to a script that calls `FFI::load` or `require`s `php/src/autoload.php`. Then only the preloaded code can use FFI.

## Example

Run this program at the root of the checkout:

```php
<?php

declare(strict_types=1);

require 'php/src/autoload.php';

use RiceMath\Numconv\Numconv;

echo Numconv::writeRoman(1994), "\n";
echo Numconv::writeCardinal(-121), "\n";
echo Numconv::parseRadix('-FF', 16), "\n";
```

Run it:

```sh
RICEMATH_NUMCONV_LIB=target/release/libricemath_numconv_capi.so php -d ffi.enable=1 example.php
```

Output:

```text
MCMXCIV
minus one hundred twenty-one
-255
```

## Errors

Catch `RiceMath\Numconv\NumconvException`. It has these public read-only fields:
`kind` (the enum `ErrorKind`: `Invalid`, `Length`, `Overflow`, `Null` or `Internal`),
`argument`, `reason`, `expected` and `found`.
The text of the exception has the form `KIND: argument: reason`.
A number that does not fit the C type gives `Overflow` and names `value`.
No status code of the C library reaches the caller.

```php
<?php

declare(strict_types=1);

require 'php/src/autoload.php';

use RiceMath\Numconv\Numconv;
use RiceMath\Numconv\NumconvException;

try {
    Numconv::parseRadix('2', 2);
} catch (NumconvException $e) {
    echo $e->kind->value, ' ', $e->argument, ' ', $e->reason, "\n";
}
```

Output:

```text
INVALID text must contain digits permitted by the base and sign rule
```

## Results with a standard deviation

No function of this library gives a result with a standard deviation or a note on its uncertainty.
A result is exact, or the call fails. `bestFraction` gives the nearest fraction; use `nearestFractionError` to read the signed error of a fraction.

## Numbers of 128 bits

PHP has no integer of 128 bits. A value of 128 bits is a decimal string, such as `'170141183460469231731687303715884105727'`. A PHP `int` is also accepted as input. A result of 128 bits is a decimal string.
A limit such as `maxDenominator` is a PHP `int` of 0 or more. A negative limit gives `Overflow`.
A fraction is the class `Fraction` (`numerator`, `denominator`) in lowest terms. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.
The classes `Fraction`, `Parts` and `DecimalText` are `readonly`.
Each method uses its own memory and keeps none after the call.
The C library has no callback and no `float` (32-bit) form, so this package has only the `float` form of PHP, which is a 64-bit double.
The package has no call with `bulk` or `batch` in its name.

## Functions

| Method | Inputs (with units) | Result (with unit) |
|---|---|---|
| `writeRoman(int $value): string` | `value`: whole number 1 to 3999, no unit | `string`: the Roman numeral |
| `parseRoman(string $text): int` | `text`: a Roman numeral | `int`: the number, no unit |
| `writeCardinal(int\|string $value): string` | `value`: signed 128-bit whole number, no unit | `string`: the English name |
| `writeOrdinal(int\|string $value): string` | `value`: unsigned 128-bit whole number, no unit | `string`: the English ordinal name |
| `writeOrdinalNumber(int\|string $value): string` | `value`: unsigned 128-bit whole number, no unit | `string`: the ordinal with digits, such as `21st` |
| `parseCardinal(string $text): string` | `text`: the English name that `writeCardinal` gives | `string`: the number in decimal digits, no unit |
| `writeRadix(int\|string $value, int $base): string` | `value`: signed 128-bit whole number; `base`: 2 to 36 (no units) | `string`: the digits |
| `parseRadix(string $text, int $base): string` | `text`: digits; `base`: 2 to 36 (no units) | `string`: the number in decimal digits |
| `writeNegativeRadix(int\|string $value, int $base): string` | `value`: signed 128-bit whole number; `base`: the size 2 to 36 of the base -base | `string`: the digits |
| `parseNegativeRadix(string $text, int $base): string` | `text`: digits; `base`: the size 2 to 36 of the base -base | `string`: the number in decimal digits |
| `writeBalancedTernary(int\|string $value): string` | `value`: signed 128-bit whole number, no unit | `string`: digits `-`, `0` and `+` |
| `parseBalancedTernary(string $text): string` | `text`: balanced ternary digits | `string`: the number in decimal digits |
| `decimalTextToFraction(string $text): Fraction` | `text`: decimal text such as `1.50` | `Fraction`: numerator and denominator in lowest terms, no unit |
| `floatToFractionExact(float $x): Fraction` | `x`: a number (no unit; it must be finite) | `Fraction`: the exact value of the `float` |
| `bestFraction(float $x, int $maxDenominator): Fraction` | `x`: a number (no unit); `maxDenominator`: 1 or more | `Fraction`: the nearest fraction with a denominator of at most `maxDenominator` |
| `bestFractionExact(int\|string $numerator, int\|string $denominator, int $maxDenominator): Fraction` | an exact fraction (no unit); `maxDenominator`: 1 or more | `Fraction`: the nearest fraction with a denominator of at most `maxDenominator` |
| `bestFractionText(string $text, int $maxDenominator): Fraction` | `text`: decimal text; `maxDenominator`: 1 or more | `Fraction`: the nearest fraction with a denominator of at most `maxDenominator` |
| `nearestFractionOf(float $x, int $denominator): Parts` | `x`: a number (no unit); `denominator`: 1 or more | `Parts`: whole, numerator and denominator, not reduced |
| `nearestFractionError(float $x, int $denominator): float` | `x`: a number (no unit); `denominator`: 1 or more | `float`: signed error of that fraction, in the unit of `x` |
| `writeMixed(int\|string $numerator, int\|string $denominator): string` | `numerator`: signed; `denominator`: 1 or more (no units) | `string`: a mixed number such as `133 15/26` |
| `writeFraction(int\|string $numerator, int\|string $denominator): string` | `numerator`: signed; `denominator`: 1 or more (no units) | `string`: a fraction such as `37/16` |
| `parseFraction(string $text): Fraction` | `text`: `37/16` or `2 5/16` | `Fraction`: numerator and denominator in lowest terms, no unit |
| `isTerminatingDecimal(int\|string $denominator): bool` | `denominator`: 1 or more (no unit) | `bool`: true when the decimal form is finite |
| `decimalDigitsNeeded(int\|string $denominator): int` | `denominator`: 1 or more, with a finite decimal form | `int`: number of digits after the point |
| `fractionToDecimalText(int\|string $numerator, int\|string $denominator, int $digits, Rounding $rounding): DecimalText` | `numerator`, `denominator` (no units); `digits`: digits after the point; `rounding`: `HalfEven`, `HalfUp` or `TowardZero` | `DecimalText`: `text`, and `exact` (true when no digit was lost) |
| `writeFeetInches(float $totalInches, int $denominator): string` | `totalInches`: length in inches; `denominator`: 1 or more, parts of an inch | `string`: feet and inches, such as `5' 3 7/16"` |

English only. No currency.

### `writeRoman`

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Call:** `Numconv::writeRoman(int $value): string`

**Inputs:** `value`: whole number 1 to 3999, no unit.

**Result:** `string`: the Roman numeral. A failure throws `NumconvException`.

### `parseRoman`

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Call:** `Numconv::parseRoman(string $text): int`

**Inputs:** `text`: a Roman numeral.

**Result:** `int`: the number, no unit. A failure throws `NumconvException`.

### `writeCardinal`

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Call:** `Numconv::writeCardinal(int|string $value): string`

**Inputs:** `value`: signed 128-bit whole number, no unit.

**Result:** `string`: the English name. A failure throws `NumconvException`.

### `writeOrdinal`

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Call:** `Numconv::writeOrdinal(int|string $value): string`

**Inputs:** `value`: unsigned 128-bit whole number, no unit.

**Result:** `string`: the English ordinal name. A failure throws `NumconvException`.

### `writeOrdinalNumber`

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Call:** `Numconv::writeOrdinalNumber(int|string $value): string`

**Inputs:** `value`: unsigned 128-bit whole number, no unit.

**Result:** `string`: the ordinal with digits, such as `21st`. A failure throws `NumconvException`.

### `parseCardinal`

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Call:** `Numconv::parseCardinal(string $text): string`

**Inputs:** `text`: the English name that `writeCardinal` gives.

**Result:** `string`: the number in decimal digits, no unit. A failure throws `NumconvException`.

### `writeRadix`

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Call:** `Numconv::writeRadix(int|string $value, int $base): string`

**Inputs:** `value`: signed 128-bit whole number; `base`: 2 to 36 (no units).

**Result:** `string`: the digits. A failure throws `NumconvException`.

### `parseRadix`

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Call:** `Numconv::parseRadix(string $text, int $base): string`

**Inputs:** `text`: digits; `base`: 2 to 36 (no units).

**Result:** `string`: the number in decimal digits. A failure throws `NumconvException`.

### `writeNegativeRadix`

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Call:** `Numconv::writeNegativeRadix(int|string $value, int $base): string`

**Inputs:** `value`: signed 128-bit whole number; `base`: the size 2 to 36 of the base -base.

**Result:** `string`: the digits. A failure throws `NumconvException`.

### `parseNegativeRadix`

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Call:** `Numconv::parseNegativeRadix(string $text, int $base): string`

**Inputs:** `text`: digits; `base`: the size 2 to 36 of the base -base.

**Result:** `string`: the number in decimal digits. A failure throws `NumconvException`.

### `writeBalancedTernary`

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Call:** `Numconv::writeBalancedTernary(int|string $value): string`

**Inputs:** `value`: signed 128-bit whole number, no unit.

**Result:** `string`: digits `-`, `0` and `+`. A failure throws `NumconvException`.

### `parseBalancedTernary`

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Call:** `Numconv::parseBalancedTernary(string $text): string`

**Inputs:** `text`: balanced ternary digits.

**Result:** `string`: the number in decimal digits. A failure throws `NumconvException`.

### `decimalTextToFraction`

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Call:** `Numconv::decimalTextToFraction(string $text): Fraction`

**Inputs:** `text`: decimal text such as `1.50`.

**Result:** `Fraction`: numerator and denominator in lowest terms, no unit. A failure throws `NumconvException`.

### `floatToFractionExact`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Call:** `Numconv::floatToFractionExact(float $x): Fraction`

**Inputs:** `x`: a number (no unit; it must be finite).

**Result:** `Fraction`: the exact value of the `float`. A failure throws `NumconvException`.

### `bestFraction`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Call:** `Numconv::bestFraction(float $x, int $maxDenominator): Fraction`

**Inputs:** `x`: a number (no unit); `maxDenominator`: 1 or more.

**Result:** `Fraction`: the nearest fraction with a denominator of at most `maxDenominator`. A failure throws `NumconvException`.

### `bestFractionExact`

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Call:** `Numconv::bestFractionExact(int|string $numerator, int|string $denominator, int $maxDenominator): Fraction`

**Inputs:** an exact fraction (no unit); `maxDenominator`: 1 or more.

**Result:** `Fraction`: the nearest fraction with a denominator of at most `maxDenominator`. A failure throws `NumconvException`.

### `bestFractionText`

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Call:** `Numconv::bestFractionText(string $text, int $maxDenominator): Fraction`

**Inputs:** `text`: decimal text; `maxDenominator`: 1 or more.

**Result:** `Fraction`: the nearest fraction with a denominator of at most `maxDenominator`. A failure throws `NumconvException`.

### `nearestFractionOf`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Call:** `Numconv::nearestFractionOf(float $x, int $denominator): Parts`

**Inputs:** `x`: a number (no unit); `denominator`: 1 or more.

**Result:** `Parts`: whole, numerator and denominator, not reduced. A failure throws `NumconvException`.

### `nearestFractionError`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Call:** `Numconv::nearestFractionError(float $x, int $denominator): float`

**Inputs:** `x`: a number (no unit); `denominator`: 1 or more.

**Result:** `float`: signed error of that fraction, in the unit of `x`. A failure throws `NumconvException`.

### `writeMixed`

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Call:** `Numconv::writeMixed(int|string $numerator, int|string $denominator): string`

**Inputs:** `numerator`: signed; `denominator`: 1 or more (no units).

**Result:** `string`: a mixed number such as `133 15/26`. A failure throws `NumconvException`.

### `writeFraction`

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Call:** `Numconv::writeFraction(int|string $numerator, int|string $denominator): string`

**Inputs:** `numerator`: signed; `denominator`: 1 or more (no units).

**Result:** `string`: a fraction such as `37/16`. A failure throws `NumconvException`.

### `parseFraction`

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Call:** `Numconv::parseFraction(string $text): Fraction`

**Inputs:** `text`: `37/16` or `2 5/16`.

**Result:** `Fraction`: numerator and denominator in lowest terms, no unit. A failure throws `NumconvException`.

### `isTerminatingDecimal`

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Call:** `Numconv::isTerminatingDecimal(int|string $denominator): bool`

**Inputs:** `denominator`: 1 or more (no unit).

**Result:** `bool`: true when the decimal form is finite. A failure throws `NumconvException`.

### `decimalDigitsNeeded`

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Call:** `Numconv::decimalDigitsNeeded(int|string $denominator): int`

**Inputs:** `denominator`: 1 or more, with a finite decimal form.

**Result:** `int`: number of digits after the point. A failure throws `NumconvException`.

### `fractionToDecimalText`

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Call:** `Numconv::fractionToDecimalText(int|string $numerator, int|string $denominator, int $digits, Rounding $rounding): DecimalText`

**Inputs:** `numerator`, `denominator` (no units); `digits`: digits after the point; `rounding`: `HalfEven`, `HalfUp` or `TowardZero`.

**Result:** `DecimalText`: `text`, and `exact` (true when no digit was lost). A failure throws `NumconvException`.

### `writeFeetInches`

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Call:** `Numconv::writeFeetInches(float $totalInches, int $denominator): string`

**Inputs:** `totalInches`: length in inches; `denominator`: 1 or more, parts of an inch.

**Result:** `string`: feet and inches, such as `5' 3 7/16"`. A failure throws `NumconvException`.

## C number forms

This package calls the plain C functions for real numbers.
It does not call the following C number forms.
The `_f32` forms need float C inputs and outputs.
The `_ratio` forms need the signed-64 `rm_ratio` C structure.
The `_i64` forms need checked signed-64 real inputs.
These C signatures are not part of this binding.
See [C number types](../docs/c-api.md#number-types) for their rules.

- `float_to_fraction_exact_f32`, `float_to_fraction_exact_ratio`, `float_to_fraction_exact_i64`.
- `best_fraction_f32`, `best_fraction_ratio`, `best_fraction_i64`.
- `nearest_fraction_of_f32`, `nearest_fraction_of_ratio`, `nearest_fraction_of_i64`.
- `nearest_fraction_error_f32`, `nearest_fraction_error_ratio`, `nearest_fraction_error_i64`.

## Release notes

This is the first PHP release: all 26 plain functions of the C library. It is not on Packagist yet.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/php)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
