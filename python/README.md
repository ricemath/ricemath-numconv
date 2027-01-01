# pyrmathnumconv

**Languages:** [Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

Convert integers and fractions to text and back with the Rust C library.
The package uses ctypes. It has no Python dependencies.
Python 3.10 or later is required. Each wheel contains the shared library.
Both MIT and Apache-2.0 licences are included.

## Install

```sh
pip install pyrmathnumconv==0.1.0
```

If the registry does not have this version, build it from the source:

Rust and Cargo are required. The build uses no network. Run from the repository root:

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
python3 python/build_backend.py target/python-wheel
python3 -m pip install --no-index --find-links target/python-wheel pyrmathnumconv
```

After the C build, a Python build frontend can also build from `python/pyproject.toml`.
Use `--no-build-isolation` for an offline build.
Install a wheel built for your operating system and architecture.
Rust is not required to use the wheel.

## Example

Whole numbers:

```python
>>> import pyrmathnumconv as nc
>>> nc.write_cardinal(value=42)
'forty-two'
>>> nc.parse_radix(text='ff', base=16)
255
```

Fractions and mixed numbers:

```python
>>> import pyrmathnumconv as nc
>>> nc.best_fraction(x=3.141592653589793, max_denominator=10)
Fraction(22, 7)
>>> nc.write_mixed(num=3473, den=26)
'133 15/26'
>>> nc.write_feet_inches(total_inches=63.44, denominator=16)
'5\' 3 7/16"'
```

## Number types

Use the same function name for each number type. A Python `float` uses the
plain double form. Its result stays the same. An `int` or `fractions.Fraction`
uses the C ratio form. This form returns a `Fraction`, including for
`nearest_fraction_of` and `nearest_fraction_error`. Float inputs keep the
existing tuple and float results of these two functions.

```python
>>> from fractions import Fraction
>>> nc.best_fraction(0.375, 10)
Fraction(3, 8)
>>> nc.best_fraction(2, 10)
Fraction(2, 1)
>>> nc.best_fraction(Fraction(3, 8), 10)
Fraction(3, 8)
```

When NumPy is already imported, `numpy.float32` uses the C binary32 form.
The package does not import NumPy. NumPy remains optional.

```python
>>> import numpy as np
>>> nc.best_fraction(np.float32(0.375), 10)
Fraction(3, 8)
```

Only real arguments choose the form. A denominator or limit stays an integer.
Each current real function has one real argument, so no mixed real arguments
occur. `bool` is refused. A rounded ratio form refuses an integer that a double
cannot hold exactly, such as `2**53 + 1`. Ratio input and output fields must fit
signed 64-bit integers. Ratios follow the rounded rule in the register; they do
not promise exact rational arithmetic. A zero denominator is an error.
`Fraction(1, 0)` raises `ZeroDivisionError` before a call reaches the package.
A binary32 value above its finite range becomes infinity and is refused.

`write_feet_inches` has no binary32, integer or ratio form in the register.
Its caller buffer has no complete registered example. It keeps its current
plain binding. The other functions without real inputs keep their current
integer or text bindings. No current binding takes a list, array or structure
as a real input. Measured number forms are absent from the register.

## Errors

Catch `NumconvError`, which is a `ValueError`.
Read `kind`, `name` and `reason` for the error detail.
An overflow raises `NumconvOverflowError`, which is also an `OverflowError`.
C error detail is kept. An overflow from C names the function.
A Python input that cannot fit the C type names the argument.
Buffers and their sizes are handled inside the package.

```python
>>> try:
...     nc.parse_radix(text='2', base=2)
... except nc.NumconvError as error:
...     print(error.kind, error.name)
invalid text
```

## Functions

All integer values and bases are dimensionless. Lengths in `write_feet_inches` are in inches.
Return values are `str`, `int`, `float`, `bool`, `fractions.Fraction`, or tuples.
Names and keyword arguments match Rust. Storage arguments are omitted.

| Function | Result and rule |
|---|---|
| `write_roman(value: int) -> str` | Standard Roman numeral, 1 to 3999. |
| `parse_roman(text: str) -> int` | Read a strict standard Roman numeral. |
| `write_cardinal(value: int) -> str` | English name of a signed 128-bit integer. |
| `write_ordinal(value: int) -> str` | English ordinal name of an unsigned 128-bit integer. |
| `write_ordinal_number(value: int) -> str` | Ordinal digits, such as `21st`. Unsigned 128-bit input. |
| `parse_cardinal(text: str) -> int` | Read the exact English form from the writer. |
| `write_radix(value: int, base: int) -> str` | Signed 128-bit integer in base 2 to 36. |
| `parse_radix(text: str, base: int) -> int` | Read digits in base 2 to 36. |
| `write_negative_radix(value: int, base: int) -> str` | Signed 128-bit integer in base -base; size 2 to 36. |
| `parse_negative_radix(text: str, base: int) -> int` | Read digits in base -base; size 2 to 36. |
| `write_balanced_ternary(value: int) -> str` | Signed 128-bit integer with digits `-`, `0`, `+`. |
| `parse_balanced_ternary(text: str) -> int` | Read balanced ternary. |
| `decimal_text_to_fraction(text: str) -> Fraction` | Exact fraction of a decimal text. |
| `float_to_fraction_exact(x: float) -> Fraction` | Exact fraction of a finite double. |
| `best_fraction(x: float, max_denominator: int) -> Fraction` | Nearest fraction to a double with denominator up to `max_denominator`. |
| `best_fraction_exact(num: int, den: int, max_denominator: int) -> Fraction` | Nearest fraction to `num/den` with denominator up to `max_denominator`. |
| `best_fraction_text(text: str, max_denominator: int) -> Fraction` | Nearest fraction to a decimal text with denominator up to `max_denominator`. |
| `nearest_fraction_of(x: float, denominator: int) -> tuple[int, int, int]` | Mixed number `(whole, num, den)` rounded to `1/denominator`. |
| `nearest_fraction_error(x: float, denominator: int) -> float` | Error `x - result` of `nearest_fraction_of`. |
| `write_mixed(num: int, den: int) -> str` | Mixed number text, such as `133 15/26`. |
| `write_fraction(num: int, den: int) -> str` | Fraction text in lowest terms, such as `37/16`. |
| `parse_fraction(text: str) -> Fraction` | Read fraction, mixed number, integer, or Unicode vulgar fraction. |
| `is_terminating_decimal(den: int) -> bool` | True when `1/den` has a finite decimal expansion. |
| `decimal_digits_needed(den: int) -> int` | Number of decimal places needed for a terminating denominator. |
| `fraction_to_decimal_text(num: int, den: int, digits: int, rounding: str = 'half-even') -> tuple[str, bool]` | Decimal text with fixed places and exactness flag. |
| `write_feet_inches(total_inches: float, denominator: int) -> str` | Feet and inches with nearest fraction, such as `5' 3 7/16"`. |

English only. No currency. No iterator functions are needed:
the Rust crate has no `next_` function. Calls can run from multiple threads.

### `write_roman`

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Call:** `write_roman(value: int) -> str`

**Inputs:** `value` (`int`, no unit, 1 to 3999).

**Result:** `str`, upper-case standard Roman numeral.

**Errors:** `NumconvError` (`kind='invalid'`, `name='value'`) if `value` is not an integer from 1 to 3999.

### `parse_roman`

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Call:** `parse_roman(text: str) -> int`

**Inputs:** `text` (`str`, no unit, standard upper-case Roman numeral from `I` to `MMMCMXCIX`).

**Result:** `int`, from 1 to 3999.

**Errors:** `NumconvError` (`kind='invalid'`, `name='text'`) if `text` is not a valid standard Roman numeral.

### `write_cardinal`

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Call:** `write_cardinal(value: int) -> str`

**Inputs:** `value` (`int`, no unit, signed 128-bit range `-2**127` to `2**127 - 1`).

**Result:** `str`, English short-scale cardinal words.

**Errors:** `NumconvError` for wrong type; `NumconvOverflowError` (`name='value'`) if `value` does not fit in 128 signed bits.

### `write_ordinal`

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Call:** `write_ordinal(value: int) -> str`

**Inputs:** `value` (`int`, no unit, unsigned 128-bit range `0` to `2**128 - 1`).

**Result:** `str`, English short-scale ordinal words.

**Errors:** `NumconvError` for wrong type; `NumconvOverflowError` (`name='value'`) if `value` does not fit in 128 unsigned bits.

### `write_ordinal_number`

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Call:** `write_ordinal_number(value: int) -> str`

**Inputs:** `value` (`int`, no unit, unsigned 128-bit range `0` to `2**128 - 1`).

**Result:** `str`, decimal digits with `st`, `nd`, `rd`, or `th`.

**Errors:** `NumconvError` for wrong type; `NumconvOverflowError` (`name='value'`) if `value` does not fit in 128 unsigned bits.

### `parse_cardinal`

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Call:** `parse_cardinal(text: str) -> int`

**Inputs:** `text` (`str`, no unit, exact form produced by `write_cardinal`).

**Result:** `int`, signed 128-bit value.

**Errors:** `NumconvError` (`name='text'`) for non-standard text; `NumconvOverflowError` if the value does not fit in 128 signed bits.

### `write_radix`

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Call:** `write_radix(value: int, base: int) -> str`

**Inputs:** `value` (`int`, no unit, signed 128-bit range), `base` (`int`, no unit, 2 to 36).

**Result:** `str`, lower-case digits with optional leading `-`.

**Errors:** `NumconvError` (`name='base'`) if `base` is outside 2 to 36; `NumconvOverflowError` if `value` does not fit in 128 signed bits.

### `parse_radix`

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Call:** `parse_radix(text: str, base: int) -> int`

**Inputs:** `text` (`str`, no unit, optional `-` and valid digits), `base` (`int`, no unit, 2 to 36).

**Result:** `int`, signed 128-bit value.

**Errors:** `NumconvError` (`name='base'` or `'text'`) for invalid base or text; `NumconvOverflowError` if the value does not fit in 128 signed bits.

### `write_negative_radix`

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Call:** `write_negative_radix(value: int, base: int) -> str`

**Inputs:** `value` (`int`, no unit, signed 128-bit range), `base` (`int`, no unit, magnitude 2 to 36 for base `-base`).

**Result:** `str`, signless lower-case digits.

**Errors:** `NumconvError` (`name='base'`) if `base` is outside 2 to 36; `NumconvOverflowError` if `value` does not fit in 128 signed bits.

### `parse_negative_radix`

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Call:** `parse_negative_radix(text: str, base: int) -> int`

**Inputs:** `text` (`str`, no unit, signless digits), `base` (`int`, no unit, magnitude 2 to 36 for base `-base`).

**Result:** `int`, signed 128-bit value.

**Errors:** `NumconvError` (`name='base'` or `'text'`) for invalid base or text; `NumconvOverflowError` if the value does not fit in 128 signed bits.

### `write_balanced_ternary`

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Call:** `write_balanced_ternary(value: int) -> str`

**Inputs:** `value` (`int`, no unit, signed 128-bit range).

**Result:** `str`, digits `-`, `0`, and `+`.

**Errors:** `NumconvError` for wrong type; `NumconvOverflowError` if `value` does not fit in 128 signed bits.

### `parse_balanced_ternary`

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Call:** `parse_balanced_ternary(text: str) -> int`

**Inputs:** `text` (`str`, no unit, non-empty string of `-`, `0`, `+`).

**Result:** `int`, signed 128-bit value.

**Errors:** `NumconvError` (`name='text'`) for empty or invalid text; `NumconvOverflowError` if the value does not fit in 128 signed bits.

### `decimal_text_to_fraction`

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Call:** `decimal_text_to_fraction(text: str) -> fractions.Fraction`

**Inputs:** `text` (`str`, no unit, decimal text with optional sign, point, and exponent).

**Result:** `fractions.Fraction` in lowest terms (signed 128-bit numerator, unsigned 128-bit denominator).

**Errors:** `NumconvError` (`name='text'`) for invalid decimal text; `NumconvOverflowError` if the reduced fraction does not fit.

### `float_to_fraction_exact`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Call:** `float_to_fraction_exact(x: float) -> fractions.Fraction`

**Inputs:** `x` (`float`, no unit, finite IEEE 754 double).

**Result:** `fractions.Fraction` in lowest terms.

**Errors:** `NumconvError` (`name='x'`) if `x` is NaN, infinite, or not a number; `NumconvOverflowError` if the exact value does not fit.

### `best_fraction`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Call:** `best_fraction(x: float, max_denominator: int) -> fractions.Fraction`

**Inputs:** `x` (`float`, no unit, finite), `max_denominator` (`int`, no unit, `1` to `2**64 - 1`).

**Result:** `fractions.Fraction` in lowest terms. Ties go to the smaller denominator.

**Errors:** `NumconvError` (`name='x'` or `'max_denominator'`) for invalid inputs; `NumconvOverflowError` if the value does not fit.

### `best_fraction_exact`

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Call:** `best_fraction_exact(num: int, den: int, max_denominator: int) -> fractions.Fraction`

**Inputs:** `num` (`int`, no unit, signed 128-bit), `den` (`int`, no unit, unsigned 128-bit, at least 1), `max_denominator` (`int`, no unit, `1` to `2**64 - 1`).

**Result:** `fractions.Fraction` in lowest terms.

**Errors:** `NumconvError` if `den` is 0 or `max_denominator` is out of range; `NumconvOverflowError` if an integer does not fit.

### `best_fraction_text`

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Call:** `best_fraction_text(text: str, max_denominator: int) -> fractions.Fraction`

**Inputs:** `text` (`str`, no unit, decimal text), `max_denominator` (`int`, no unit, `1` to `2**64 - 1`).

**Result:** `fractions.Fraction` in lowest terms.

**Errors:** `NumconvError` for invalid text or `max_denominator`; `NumconvOverflowError` if the value does not fit.

### `nearest_fraction_of`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Call:** `nearest_fraction_of(x: float, denominator: int) -> tuple[int, int, int]`

**Inputs:** `x` (`float`, no unit, finite), `denominator` (`int`, no unit, `1` to `2**64 - 1`).

**Result:** `tuple[int, int, int]` as `(whole, num, den)`. `num` carries the sign of `x`.

**Errors:** `NumconvError` if `x` is not finite or `denominator` is out of range; `NumconvOverflowError` if the result does not fit.

### `nearest_fraction_error`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Call:** `nearest_fraction_error(x: float, denominator: int) -> float`

**Inputs:** `x` (`float`, no unit, finite), `denominator` (`int`, no unit, `1` to `2**64 - 1`).

**Result:** `float`, the signed rounding error in the unit of `x`.

**Errors:** Same as `nearest_fraction_of`.

### `write_mixed`

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Call:** `write_mixed(num: int, den: int) -> str`

**Inputs:** `num` (`int`, no unit, signed 128-bit), `den` (`int`, no unit, unsigned 128-bit, at least 1).

**Result:** `str`, reduced mixed number text.

**Errors:** `NumconvError` if `den` is 0; `NumconvOverflowError` if `num` or `den` does not fit.

### `write_fraction`

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Call:** `write_fraction(num: int, den: int) -> str`

**Inputs:** `num` (`int`, no unit, signed 128-bit), `den` (`int`, no unit, unsigned 128-bit, at least 1).

**Result:** `str`, reduced fraction text (`3/1` for whole numbers).

**Errors:** `NumconvError` if `den` is 0; `NumconvOverflowError` if `num` or `den` does not fit.

### `parse_fraction`

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Call:** `parse_fraction(text: str) -> fractions.Fraction`

**Inputs:** `text` (`str`, no unit, UTF-8 fraction, mixed number, integer, or Unicode vulgar fraction).

**Result:** `fractions.Fraction` in lowest terms.

**Errors:** `NumconvError` (`name='text'` or `'den'`) for invalid text or zero denominator; `NumconvOverflowError` if the value does not fit.

### `is_terminating_decimal`

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Call:** `is_terminating_decimal(den: int) -> bool`

**Inputs:** `den` (`int`, no unit, unsigned 128-bit, reduced denominator).

**Result:** `bool` (`False` for 0).

**Errors:** `NumconvError` for wrong type; `NumconvOverflowError` if `den` does not fit in 128 unsigned bits.

### `decimal_digits_needed`

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Call:** `decimal_digits_needed(den: int) -> int`

**Inputs:** `den` (`int`, no unit, unsigned 128-bit, reduced denominator).

**Result:** `int`, required decimal places.

**Errors:** `NumconvError` (`name='den'`) if `den` is 0 or has a prime factor other than 2 and 5; `NumconvOverflowError` if `den` does not fit.

### `fraction_to_decimal_text`

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Call:** `fraction_to_decimal_text(num: int, den: int, digits: int, rounding: str = 'half-even') -> tuple[str, bool]`

**Inputs:** `num` (`int`, no unit, signed 128-bit), `den` (`int`, no unit, unsigned 128-bit, at least 1), `digits` (`int`, no unit, 0 to 100), `rounding` (`str`, `'half-even'`, `'half-up'`, or `'toward-zero'`).

**Result:** `tuple[str, bool]` as `(text, exact)`.

**Errors:** `NumconvError` if `den` is 0, `digits` > 100, or `rounding` is unknown; `NumconvOverflowError` on 128-bit overflow.

### `write_feet_inches`

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Call:** `write_feet_inches(total_inches: float, denominator: int) -> str`

**Inputs:** `total_inches` (`float`, unit: inches, finite), `denominator` (`int`, no unit, `1` to `2**64 - 1`).

**Result:** `str`, feet and inches text.

**Errors:** Same as `nearest_fraction_of`.

## Check

The repository gate builds a wheel and tests its contents in a temporary folder.
Tests check each public function, run docstring examples, replay the generated
fixtures, check errors and integer bounds, and replay fixtures from four threads.

## Release notes

There is no release yet. Each change is in the [change log](https://github.com/ricemath/ricemath-numconv/blob/main/CHANGELOG.md).

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
