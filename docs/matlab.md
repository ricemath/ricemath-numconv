# MATLAB and Octave functions

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

The package `ricemath.numconv` writes numbers as Roman numerals, English words and digits in other bases. It reads them back too. Each function calls the ricemath numconv C library. The MATLAB code does no math.

## Install

**Status:** the package is not in a registry.

**Build with Octave.** Run these commands in the repository folder. The gate runs the same commands.

```sh
cargo build --release -p ricemath-numconv-capi
mkdir -p target/matlab
mkoctfile --mex -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c target/release/libricemath_numconv_capi.a -ldl -lpthread -lm -o target/matlab/ricemath_numconv_mex.mex
```

Then add the folders to the path:

```matlab
addpath('matlab/src', 'matlab/generated', 'target/matlab');
```

Or build the Octave package and install it. `build_pkg` writes only into the folder that you give it.

```matlab
addpath('matlab/pkg');
build_pkg('target/pkg', 'target/matlab/ricemath_numconv_mex.mex');
pkg install target/pkg/ricemath-numconv-0.1.0.tar.gz
pkg load ricemath-numconv
```

**Build with MATLAB.** Use the `mex` command with the same C files and the static library, for example `mex -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c target/release/libricemath_numconv_capi.a`. The gate does not run this build, because it has no MATLAB licence. The owner runs `checkcode` on MATLAB.

## Quick start

```matlab
text = ricemath.numconv.write_roman(1994)
[value, err] = ricemath.numconv.parse_roman('IIII')
```

The first call gives `MCMXCIV`. The second call gives an empty `value` and an `err` struct with `status` 1 and `kind_name` invalid. The full script is in the Example section.

## Functions

| Function | C export | Call |
|---|---|---|
| [`write_roman`](#write_roman) | `rm_numconv_write_roman` | `text = ricemath.numconv.write_roman(value)` |
| [`write_cardinal`](#write_cardinal) | `rm_numconv_write_cardinal` | `text = ricemath.numconv.write_cardinal(value)` |
| [`write_ordinal`](#write_ordinal) | `rm_numconv_write_ordinal` | `text = ricemath.numconv.write_ordinal(value)` |
| [`write_ordinal_number`](#write_ordinal_number) | `rm_numconv_write_ordinal_number` | `text = ricemath.numconv.write_ordinal_number(value)` |
| [`write_radix`](#write_radix) | `rm_numconv_write_radix` | `text = ricemath.numconv.write_radix(value, base)` |
| [`write_negative_radix`](#write_negative_radix) | `rm_numconv_write_negative_radix` | `text = ricemath.numconv.write_negative_radix(value, base)` |
| [`write_balanced_ternary`](#write_balanced_ternary) | `rm_numconv_write_balanced_ternary` | `text = ricemath.numconv.write_balanced_ternary(value)` |
| [`parse_roman`](#parse_roman) | `rm_numconv_parse_roman` | `value = ricemath.numconv.parse_roman(text)` |
| [`parse_cardinal`](#parse_cardinal) | `rm_numconv_parse_cardinal` | `value = ricemath.numconv.parse_cardinal(text)` |
| [`parse_radix`](#parse_radix) | `rm_numconv_parse_radix` | `value = ricemath.numconv.parse_radix(text, base)` |
| [`parse_negative_radix`](#parse_negative_radix) | `rm_numconv_parse_negative_radix` | `value = ricemath.numconv.parse_negative_radix(text, base)` |
| [`parse_balanced_ternary`](#parse_balanced_ternary) | `rm_numconv_parse_balanced_ternary` | `value = ricemath.numconv.parse_balanced_ternary(text)` |
| [`decimal_text_to_fraction`](#decimal_text_to_fraction) | `rm_numconv_decimal_text_to_fraction` | `frac = ricemath.numconv.decimal_text_to_fraction(text)` |
| [`float_to_fraction_exact`](#float_to_fraction_exact) | `rm_numconv_float_to_fraction_exact` | `frac = ricemath.numconv.float_to_fraction_exact(x)` |
| [`best_fraction`](#best_fraction) | `rm_numconv_best_fraction` | `frac = ricemath.numconv.best_fraction(x, max_den)` |
| [`best_fraction_exact`](#best_fraction_exact) | `rm_numconv_best_fraction_exact` | `frac = ricemath.numconv.best_fraction_exact(num, den, max_den)` |
| [`best_fraction_text`](#best_fraction_text) | `rm_numconv_best_fraction_text` | `frac = ricemath.numconv.best_fraction_text(text, max_den)` |
| [`nearest_fraction_of`](#nearest_fraction_of) | `rm_numconv_nearest_fraction_of` | `parts = ricemath.numconv.nearest_fraction_of(x, den)` |
| [`nearest_fraction_error`](#nearest_fraction_error) | `rm_numconv_nearest_fraction_error` | `value = ricemath.numconv.nearest_fraction_error(x, den)` |
| [`parse_fraction`](#parse_fraction) | `rm_numconv_parse_fraction` | `frac = ricemath.numconv.parse_fraction(text)` |
| [`is_terminating_decimal`](#is_terminating_decimal) | `rm_numconv_is_terminating_decimal` | `value = ricemath.numconv.is_terminating_decimal(den)` |
| [`decimal_digits_needed`](#decimal_digits_needed) | `rm_numconv_decimal_digits_needed` | `value = ricemath.numconv.decimal_digits_needed(den)` |
| [`fraction_to_decimal_text`](#fraction_to_decimal_text) | `rm_numconv_fraction_to_decimal_text` | `dec = ricemath.numconv.fraction_to_decimal_text(num, den, digits, rounding)` |
| [`write_feet_inches`](#write_feet_inches) | `rm_numconv_write_feet_inches` | `text = ricemath.numconv.write_feet_inches(inches, den)` |
| [`version`](#version) | none | `value = ricemath.numconv.version()` |

All numbers are double. A whole number above 2^53 goes in and out as decimal digit text. An array input gives a cell array of the same shape. A scalar and an array broadcast together.

### `write_roman`

**In plain words:** Calls `rm_numconv_write_roman` of the C library.

**Call:** `text = ricemath.numconv.write_roman(value)`. Use `[text, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `value` | double | none | The number to write. | Whole number from 1 to 3999 (the C library rejects 0). |

**Result:** A char row vector. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.write_roman(1994)
```

Printed output:

```text
MCMXCIV
```

**Method:** The C library takes the largest Roman part that fits, again and again.

### `write_cardinal`

**In plain words:** Calls `rm_numconv_write_cardinal` of the C library.

**Call:** `text = ricemath.numconv.write_cardinal(value)`. Use `[text, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `value` | double or text | none | The number to spell. | Whole number. Double up to 2^53, or decimal digit text. |

**Result:** A char row vector with English words. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.write_cardinal(-121)
```

Printed output:

```text
minus one hundred twenty-one
```

**Method:** The C library names groups of three digits.

### `write_ordinal`

**In plain words:** Calls `rm_numconv_write_ordinal` of the C library.

**Call:** `text = ricemath.numconv.write_ordinal(value)`. Use `[text, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `value` | double or text | none | The position to spell. | Whole number, not negative. Double up to 2^53, or decimal digit text. |

**Result:** A char row vector with English words. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.write_ordinal(21)
```

Printed output:

```text
twenty-first
```

**Method:** The C library spells the cardinal and changes the last word.

### `write_ordinal_number`

**In plain words:** Calls `rm_numconv_write_ordinal_number` of the C library.

**Call:** `text = ricemath.numconv.write_ordinal_number(value)`. Use `[text, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `value` | double or text | none | The position to write. | Whole number, not negative. Double up to 2^53, or decimal digit text. |

**Result:** A char row vector in short form. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.write_ordinal_number(21)
```

Printed output:

```text
21st
```

**Method:** The C library writes the digits and adds st, nd, rd or th.

### `write_mixed`

**In plain words:** Writes a fraction as a mixed number such as 133 15/26.

**Call:** `text = ricemath.numconv.write_mixed(num, den)`. Use `[text, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `num` | double or text | none | The numerator. | Whole number, up to 2^127 - 1 in magnitude. Double up to 2^53, or decimal digit text. |
| `den` | double or text | none | The denominator. | Whole number from 1 to 2^128 - 1. Double up to 2^53, or decimal digit text. |

**Result:** A char row vector. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the denominator is zero. Fix: use a denominator of 1 or more. See Errors.

**Example:**

```matlab
ricemath.numconv.write_mixed(133, 26)
```

Printed output:

```text
5 3/26
```

**Method:** The C library reduces the fraction and writes it.

### `write_fraction`

**In plain words:** Writes a fraction such as 37/16.

**Call:** `text = ricemath.numconv.write_fraction(num, den)`. Use `[text, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `num` | double or text | none | The numerator. | Whole number, up to 2^127 - 1 in magnitude. Double up to 2^53, or decimal digit text. |
| `den` | double or text | none | The denominator. | Whole number from 1 to 2^128 - 1. Double up to 2^53, or decimal digit text. |

**Result:** A char row vector. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the denominator is zero. Fix: use a denominator of 1 or more. See Errors.

**Example:**

```matlab
ricemath.numconv.write_fraction(37, 16)
```

Printed output:

```text
37/16
```

**Method:** The C library reduces the fraction and writes it.

### `write_radix`

**In plain words:** Calls `rm_numconv_write_radix` of the C library.

**Call:** `text = ricemath.numconv.write_radix(value, base)`. Use `[text, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `value` | double or text | none | The number to write. | Whole number. Double up to 2^53, or decimal digit text. |
| `base` | double | none | The base. | Whole number from 2 to 36. |

**Result:** A char row vector of lower case digits. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.write_radix(255, 16)
```

Printed output:

```text
ff
```

**Method:** The C library divides by the base and collects the remainders.

### `write_negative_radix`

**In plain words:** Calls `rm_numconv_write_negative_radix` of the C library.

**Call:** `text = ricemath.numconv.write_negative_radix(value, base)`. Use `[text, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `value` | double or text | none | The number to write. | Whole number. Double up to 2^53, or decimal digit text. |
| `base` | double | none | The size of the negative base. | Whole number. The C library checks it. |

**Result:** A char row vector. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.write_negative_radix(6, 2)
```

Printed output:

```text
11010
```

**Method:** The C library divides by the negative base and keeps each remainder not negative.

### `write_balanced_ternary`

**In plain words:** Calls `rm_numconv_write_balanced_ternary` of the C library.

**Call:** `text = ricemath.numconv.write_balanced_ternary(value)`. Use `[text, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `value` | double or text | none | The number to write. | Whole number. Double up to 2^53, or decimal digit text. |

**Result:** A char row vector of +, 0 and -. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.write_balanced_ternary(8)
```

Printed output:

```text
+0-
```

**Method:** The C library uses base 3 with the digits -1, 0 and 1.

### `parse_roman`

**In plain words:** Calls `rm_numconv_parse_roman` of the C library.

**Call:** `value = ricemath.numconv.parse_roman(text)`. Use `[value, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `text` | char or cell | none | The Roman numeral. | A standard numeral from I to MMMCMXCIX. |

**Result:** A double. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.parse_roman('MCMXCIV')
```

Printed output:

```text
1994
```

**Method:** The C library reads the parts from the left and checks the standard form.

### `parse_cardinal`

**In plain words:** Calls `rm_numconv_parse_cardinal` of the C library.

**Call:** `value = ricemath.numconv.parse_cardinal(text)`. Use `[value, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `text` | char or cell | none | The English words. | Only the text that write_cardinal writes. |

**Result:** Decimal digit text. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.parse_cardinal('minus one hundred twenty-one')
```

Printed output:

```text
-121
```

**Method:** The C library reads the words and adds up their values.

### `parse_radix`

**In plain words:** Calls `rm_numconv_parse_radix` of the C library.

**Call:** `value = ricemath.numconv.parse_radix(text, base)`. Use `[value, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `text` | char or cell | none | The digits. | Digits of the base. A minus sign is allowed. |
| `base` | double | none | The base. | Whole number from 2 to 36. |

**Result:** Decimal digit text. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.parse_radix('ff', 16)
```

Printed output:

```text
255
```

**Method:** The C library multiplies by the base and adds each digit.

### `parse_negative_radix`

**In plain words:** Calls `rm_numconv_parse_negative_radix` of the C library.

**Call:** `value = ricemath.numconv.parse_negative_radix(text, base)`. Use `[value, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `text` | char or cell | none | The digits. | Digits of the negative base. |
| `base` | double | none | The size of the negative base. | Whole number. The C library checks it. |

**Result:** Decimal digit text. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.parse_negative_radix('11010', 2)
```

Printed output:

```text
6
```

**Method:** The C library adds each digit times a power of the negative base.

### `parse_balanced_ternary`

**In plain words:** Calls `rm_numconv_parse_balanced_ternary` of the C library.

**Call:** `value = ricemath.numconv.parse_balanced_ternary(text)`. Use `[value, err] = ...` for the two-output form.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `text` | char or cell | none | The digits. | Only +, 0 and -. |

**Result:** Decimal digit text. In the two-output form the result is `[]` when the call fails.

**Errors:** `ricemath:numconv:invalid`. Cause: the input is not valid for the function. Fix: use a value inside the limits. See Errors.

**Example:**

```matlab
ricemath.numconv.parse_balanced_ternary('+0-')
```

Printed output:

```text
8
```

**Method:** The C library adds each digit times a power of 3.

### `version`

**In plain words:** Gives the version of the C library.

**Call:** `value = ricemath.numconv.version()`

**Inputs:** None.

**Result:** A char row vector, for example `0.1.0`.

**Errors:** None.

**Example:**

```matlab
ricemath.numconv.version()
```

Printed output:

```text
0.1.0
```

**Method:** The function reads the version text of the C library.

## Errors

With one output, a C error becomes a MATLAB error. The identifier is `ricemath:numconv:<kind>`. The kind is `invalid`, `length`, `overflow`, `null` or `internal`. The message holds the detail text of the C library.

With two outputs, no error is thrown. The result is `[]`. The second output is a struct with the fields `status`, `kind_name`, `message` and `argument` (the name of the bad argument).

## Number types

Every number is a double. Integer and logical classes are converted to double. A number that does not fit the C type gives `ricemath:numconv:overflow`. It is never rounded. Use decimal digit text for whole numbers above 2^53.

## Accuracy

The text results hold the same bytes as the Rust core. The tests replay every fixture row and compare the bytes, the status codes and the detail fields. There is no rounding.

## Release notes

Version 0.1.0. First version.

## Help

Type `help ricemath.numconv.write_roman` in Octave for the text of one function. See also [the C API](c-api.md).

## Technical notes

**Lint and tests.** The gate runs `miss_hit` (`mh_style`, `mh_lint`, `mh_metric`), a lint of the gateway C file, a check that `matlab/generated/` matches the C header, and the Octave tests in `matlab/tests/`, including the replay of the fixtures. A lint exception is written as `%| pragma Justify(mh_metric, "<metric>", "<reason>");` or `% mh:ignore_style -- <reason>`.

## Example

The script `matlab/examples/example.m`:

```matlab
% EXAMPLE Typical calls of ricemath.numconv and one error in the two-output form.
%   Run it with the folders matlab/src, matlab/generated and the MEX file on the path.
%
%   Copyright (c) 2026 Kevin J. Rice

fprintf('roman: %s\n', ricemath.numconv.write_roman(1994));
fprintf('cardinal: %s\n', ricemath.numconv.write_cardinal(-121));
fprintf('radix: %s\n', ricemath.numconv.write_radix(255, 16));
fprintf('parsed: %.12g\n', ricemath.numconv.parse_roman('MCMXCIV'));
fprintf('ternary: %s\n', ricemath.numconv.write_balanced_ternary(8));
[value, err] = ricemath.numconv.parse_roman('IIII');
fprintf('empty: %d\n', isempty(value));
fprintf('error: status %d, kind %s, argument %s\n', err.status, err.kind_name, err.argument);
```

<!-- expected output of matlab/examples/example.m -->

```text
roman: MCMXCIV
cardinal: minus one hundred twenty-one
radix: ff
parsed: 1994
ternary: +0-
empty: 1
error: status 1, kind invalid, argument text
```

---

[https://justanyone.com](https://justanyone.com)



## Fraction functions

These 12 functions take scalars only (a number, or a char row vector where the call says text). A fraction result is a struct with the fields `num` and `den`, both decimal digit text. In the two-output form the result is `[]` when the call fails. One output raises `ricemath:numconv:<kind>`; see Errors. The tests replay `tests/fixtures/fraction.tsv` through each function (`matlab/tests/test_fractions.m`).

### `decimal_text_to_fraction`

**In plain words:** Reads a decimal text such as 1.50 as an exact fraction.

**Call:** `frac = ricemath.numconv.decimal_text_to_fraction(text)`.

**Example:** `ricemath.numconv.decimal_text_to_fraction(1.50)` gives 3/2.

### `float_to_fraction_exact`

**In plain words:** Writes a double as the exact fraction of its bits.

**Call:** `frac = ricemath.numconv.float_to_fraction_exact(x)`.

**Example:** `ricemath.numconv.float_to_fraction_exact(0.5)` gives 1/2.

### `best_fraction`

**In plain words:** Finds the nearest fraction with a denominator up to `max_den`.

**Call:** `frac = ricemath.numconv.best_fraction(x, max_den)`.

**Example:** `ricemath.numconv.best_fraction(3.141592653589793, 10)` gives 22/7.

### `best_fraction_exact`

**In plain words:** Finds the nearest fraction to an exact fraction, with a denominator up to `max_den`.

**Call:** `frac = ricemath.numconv.best_fraction_exact(num, den, max_den)`.

**Example:** `ricemath.numconv.best_fraction_exact(355, 113, 10)` gives 22/7.

### `best_fraction_text`

**In plain words:** Finds the nearest fraction of a decimal text.

**Call:** `frac = ricemath.numconv.best_fraction_text(text, max_den)`.

**Example:** `ricemath.numconv.best_fraction_text('0.333', 10)` gives 1/3.

### `nearest_fraction_of`

**In plain words:** Splits a number into a whole part and a fraction with the given denominator.

**Call:** `parts = ricemath.numconv.nearest_fraction_of(x, den)`.

**Example:** `ricemath.numconv.nearest_fraction_of(63.44, 16)` gives whole 63, num 7, den 16.

### `nearest_fraction_error`

**In plain words:** Gives the error of the nearest fraction with the given denominator (double).

**Call:** `value = ricemath.numconv.nearest_fraction_error(x, den)`.

**Example:** `ricemath.numconv.nearest_fraction_error(0.5, 1)` gives 0.5.

### `parse_fraction`

**In plain words:** Reads a fraction such as 37/16 or a mixed number such as 2 5/16.

**Call:** `frac = ricemath.numconv.parse_fraction(text)`.

**Example:** `ricemath.numconv.parse_fraction('2 5/16')` gives 37/16.

### `is_terminating_decimal`

**In plain words:** Tells if 1/den has a finite decimal form (logical).

**Call:** `value = ricemath.numconv.is_terminating_decimal(den)`.

**Example:** `ricemath.numconv.is_terminating_decimal(8)` gives 1.

### `decimal_digits_needed`

**In plain words:** Counts the decimal places of 1/den when it is finite (double).

**Call:** `value = ricemath.numconv.decimal_digits_needed(den)`.

**Example:** `ricemath.numconv.decimal_digits_needed(8)` gives 3.

### `fraction_to_decimal_text`

**In plain words:** Writes a fraction as decimal text. `rounding` is 0, 1, 2 or the text `half-even`, `half-up`, `toward-zero`. The result is a struct with `text` and `exact` (logical).

**Call:** `dec = ricemath.numconv.fraction_to_decimal_text(num, den, digits, rounding)`.

**Example:** `ricemath.numconv.fraction_to_decimal_text(1, 8, 3, 'half-even')` gives text 0.125, exact 1.

### `write_feet_inches`

**In plain words:** Writes inches as feet, inches and a fraction.

**Call:** `text = ricemath.numconv.write_feet_inches(inches, den)`.

**Example:** `ricemath.numconv.write_feet_inches(63.44, 16)` gives 5' 3 7/16".

**Errors:** an invalid input (zero denominator, a value that is not finite, a text that is not a number, an array input) gives `ricemath:numconv:invalid`. A value that is too large gives `ricemath:numconv:overflow`.

## Functions that MATLAB and Octave do not have

None. Each function of the C header is in the package `ricemath.numconv`. The test `matlab/tests/test_fractions.m` reads the header and fails when a function has no wrapper.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
