# Excel add-in

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

This add-in gives Excel twelve functions in the namespace `NUMCONV`. They turn whole numbers into text and text back into whole numbers. They write Roman numerals, English number names, and digits in many bases. For the idea of each function, see [the functions page](pages/functions.md).

## Install

- The add-in is not published. Build it from a clone. See "Build and sideload" below.
- The add-in has no runtime dependency. It loads one WebAssembly file.
- The functions use double precision only. A whole-number input is at most 2^53 in absolute value.

## Quick start

Type these formulas in a cell:

```text
=NUMCONV.WRITE_ROMAN(1994)
=NUMCONV.WRITE_ROMAN(4000)
```

The first cell shows `MCMXCIV`. The second cell shows the error `#NUM!`. When you point at the error, Excel shows `invalid input: value`.

## Functions

| Excel name | Arguments | Result | Rust function |
| --- | --- | --- | --- |
| `NUMCONV.PARSE_CARDINAL` | text | digit text | `parse::parse_cardinal` |
| `NUMCONV.WRITE_RADIX` | value, base | text | `radix::write_radix` |
| `NUMCONV.PARSE_RADIX` | text, base | digit text | `radix::parse_radix` |
| `NUMCONV.WRITE_NEGATIVE_RADIX` | value, base | text | `radix::write_negative_radix` |
| `NUMCONV.PARSE_NEGATIVE_RADIX` | text, base | digit text | `radix::parse_negative_radix` |
| `NUMCONV.WRITE_BALANCED_TERNARY` | value | text | `radix::write_balanced_ternary` |
| `NUMCONV.PARSE_BALANCED_TERNARY` | text | digit text | `radix::parse_balanced_ternary` |
| `NUMCONV.WRITE_ROMAN` | value | text | `roman::write_roman` |
| `NUMCONV.PARSE_ROMAN` | text | number | `roman::parse_roman` |
| `NUMCONV.WRITE_CARDINAL` | value | text | `words::write_cardinal` |
| `NUMCONV.WRITE_ORDINAL` | value | text | `words::write_ordinal` |
| `NUMCONV.WRITE_ORDINAL_NUMBER` | value | text | `words::write_ordinal_number` |
| `NUMCONV.DECIMAL_TEXT_TO_FRACTION` | text | text or number | `fraction::decimal_text_to_fraction` |
| `NUMCONV.FLOAT_TO_FRACTION_EXACT` | value | text or number | `fraction::float_to_fraction_exact` |
| `NUMCONV.BEST_FRACTION` | value, maxDenominator | text or number | `fraction::best_fraction` |
| `NUMCONV.BEST_FRACTION_MIXED` | value, maxDenominator | text or number | `fraction::best_fraction_mixed` |
| `NUMCONV.BEST_FRACTION_VALUE` | value, maxDenominator | text or number | `fraction::best_fraction_value` |
| `NUMCONV.BEST_FRACTION_EXACT` | num, den, maxDenominator | text or number | `fraction::best_fraction_exact` |
| `NUMCONV.BEST_FRACTION_TEXT` | text, maxDenominator | text or number | `fraction::best_fraction_text` |
| `NUMCONV.NEAREST_FRACTION_OF` | value, denominator | text or number | `fraction::nearest_fraction_of` |
| `NUMCONV.NEAREST_FRACTION_ERROR` | value, denominator | text or number | `fraction::nearest_fraction_error` |
| `NUMCONV.WRITE_MIXED` | num, den | text or number | `fraction::write_mixed` |
| `NUMCONV.WRITE_FRACTION` | num, den | text or number | `fraction::write_fraction` |
| `NUMCONV.PARSE_FRACTION` | text | text or number | `fraction::parse_fraction` |
| `NUMCONV.PARSE_FRACTION_VALUE` | text | text or number | `fraction::parse_fraction_value` |
| `NUMCONV.IS_TERMINATING_DECIMAL` | den | text or number | `fraction::is_terminating_decimal` |
| `NUMCONV.DECIMAL_DIGITS_NEEDED` | den | text or number | `fraction::decimal_digits_needed` |
| `NUMCONV.FRACTION_TO_DECIMAL_TEXT` | num, den, digits, rounding | text or number | `fraction::fraction_to_decimal_text` |
| `NUMCONV.WRITE_FEET_INCHES` | totalInches, denominator | text or number | `fraction::write_feet_inches` |

### `PARSE_CARDINAL`

**In plain words:** Reads an English number name and gives its value.

**Call:** `=NUMCONV.PARSE_CARDINAL(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | English cardinal name, such as "forty-two" | exact lower-case form |

**Result:** The value as digit text.

**Errors:** `#NUM!` when the text is not a valid name. Fix: use the form that `WRITE_CARDINAL` writes.

**Example:** `=NUMCONV.PARSE_CARDINAL("forty-two")` shows `42`.

**Method:** Calls `parse_cardinal` of the wasm wrapper.

### `WRITE_RADIX`

**In plain words:** Writes a whole number in a base from 2 to 36.

**Call:** `=NUMCONV.WRITE_RADIX(value, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | whole number | absolute value up to 2^53 |
| base | number | none | the base | whole number from 2 to 36 |

**Result:** The digits as text.

**Errors:** `#NUM!` when the value is not a whole number in range or the base is out of range. Fix: use a whole number and a base from 2 to 36.

**Example:** `=NUMCONV.WRITE_RADIX(255, 16)` shows `ff`.

**Method:** Calls `write_radix` of the wasm wrapper.

### `PARSE_RADIX`

**In plain words:** Reads digits in a base and gives the value.

**Call:** `=NUMCONV.PARSE_RADIX(text, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | digits in the base | digits valid for the base |
| base | number | none | the base | whole number from 2 to 36 |

**Result:** The value as digit text.

**Errors:** `#NUM!` for a wrong digit or base. `#VALUE!` (overflow) when the value does not fit. Fix: use fewer digits.

**Example:** `=NUMCONV.PARSE_RADIX("ff", 16)` shows `255`.

**Method:** Calls `parse_radix` of the wasm wrapper.

### `WRITE_NEGATIVE_RADIX`

**In plain words:** Writes a whole number in a negative base, such as -2.

**Call:** `=NUMCONV.WRITE_NEGATIVE_RADIX(value, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | whole number | absolute value up to 2^53 |
| base | number | none | size of the negative base | whole number from 2 to 36 |

**Result:** The digits as text.

**Errors:** `#NUM!` for a value or base out of range. Fix: use a whole number and a base from 2 to 36.

**Example:** `=NUMCONV.WRITE_NEGATIVE_RADIX(6, 2)` shows `11010`.

**Method:** Calls `write_negative_radix` of the wasm wrapper.

### `PARSE_NEGATIVE_RADIX`

**In plain words:** Reads digits in a negative base and gives the value.

**Call:** `=NUMCONV.PARSE_NEGATIVE_RADIX(text, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | digits in the negative base | digits valid for the base |
| base | number | none | size of the negative base | whole number from 2 to 36 |

**Result:** The value as digit text.

**Errors:** `#NUM!` for a wrong digit or base. `#VALUE!` (overflow) when the value does not fit. Fix: check the digits.

**Example:** `=NUMCONV.PARSE_NEGATIVE_RADIX("11010", 2)` shows `6`.

**Method:** Calls `parse_negative_radix` of the wasm wrapper.

### `WRITE_BALANCED_TERNARY`

**In plain words:** Writes a whole number in balanced ternary with the signs `-`, `0` and `+`.

**Call:** `=NUMCONV.WRITE_BALANCED_TERNARY(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | whole number | absolute value up to 2^53 |

**Result:** The digits as text.

**Errors:** `#NUM!` when the value is not a whole number in range. Fix: use a whole number.

**Example:** `=NUMCONV.WRITE_BALANCED_TERNARY(8)` shows `+0-`.

**Method:** Calls `write_balanced_ternary` of the wasm wrapper.

### `PARSE_BALANCED_TERNARY`

**In plain words:** Reads balanced ternary text and gives the value.

**Call:** `=NUMCONV.PARSE_BALANCED_TERNARY(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | balanced ternary digits | only `-`, `0` and `+` |

**Result:** The value as digit text.

**Errors:** `#NUM!` for a wrong sign. `#VALUE!` (overflow) when the value does not fit. Fix: use only `-`, `0` and `+`.

**Example:** `=NUMCONV.PARSE_BALANCED_TERNARY("+0-")` shows `8`.

**Method:** Calls `parse_balanced_ternary` of the wasm wrapper.

### `WRITE_ROMAN`

**In plain words:** Writes a whole number as a Roman numeral.

**Call:** `=NUMCONV.WRITE_ROMAN(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | whole number | 1 to 3999 |

**Result:** The Roman numeral as text.

**Errors:** `#NUM!` when the value is outside 1 to 3999. Fix: use a value in range.

**Example:** `=NUMCONV.WRITE_ROMAN(2024)` shows `MMXXIV`.

**Method:** Calls `write_roman` of the wasm wrapper.

### `PARSE_ROMAN`

**In plain words:** Reads a strict Roman numeral and gives its value.

**Call:** `=NUMCONV.PARSE_ROMAN(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | Roman numeral | strict form, upper case |

**Result:** The value as a number.

**Errors:** `#NUM!` when the numeral is not in the strict form, such as `IIII`. Fix: use the standard form.

**Example:** `=NUMCONV.PARSE_ROMAN("XLII")` shows `42`.

**Method:** Calls `parse_roman` of the wasm wrapper.

### `WRITE_CARDINAL`

**In plain words:** Writes a whole number as English words.

**Call:** `=NUMCONV.WRITE_CARDINAL(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | whole number | absolute value up to 2^53 |

**Result:** The English name as text.

**Errors:** `#NUM!` when the value is not a whole number in range. Fix: use a whole number.

**Example:** `=NUMCONV.WRITE_CARDINAL(1234)` shows `one thousand two hundred thirty-four`.

**Method:** Calls `write_cardinal` of the wasm wrapper.

### `WRITE_ORDINAL`

**In plain words:** Writes a position as an English word, such as "twenty-first".

**Call:** `=NUMCONV.WRITE_ORDINAL(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | whole number | 0 to 2^53 |

**Result:** The ordinal name as text.

**Errors:** `#NUM!` when the value is not a whole number in range. Fix: use a whole number from 0.

**Example:** `=NUMCONV.WRITE_ORDINAL(21)` shows `twenty-first`.

**Method:** Calls `write_ordinal` of the wasm wrapper.

### `WRITE_ORDINAL_NUMBER`

**In plain words:** Writes a position in short form, such as "21st".

**Call:** `=NUMCONV.WRITE_ORDINAL_NUMBER(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | whole number | 0 to 2^53 |

**Result:** The short ordinal as text.

**Errors:** `#NUM!` when the value is not a whole number in range. Fix: use a whole number from 0.

**Example:** `=NUMCONV.WRITE_ORDINAL_NUMBER(112)` shows `112th`.

**Method:** Calls `write_ordinal_number` of the wasm wrapper.

### `DECIMAL_TEXT_TO_FRACTION`

**In plain words:** Exact fraction of a decimal text, such as "0.125".

**Call:** `=NUMCONV.DECIMAL_TEXT_TO_FRACTION(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | Decimal number as text, for example "-0.75" or "1.5e-3". | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `FLOAT_TO_FRACTION_EXACT`

**In plain words:** Exact fraction of a number.

**Call:** `=NUMCONV.FLOAT_TO_FRACTION_EXACT(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | Finite number. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `BEST_FRACTION`

**In plain words:** Fraction nearest to a number with a limited denominator.

**Call:** `=NUMCONV.BEST_FRACTION(value, maxDenominator)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | Finite number. | see meaning |
| maxDenominator | number | none | Largest denominator, whole number from 1 to 2^53. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `BEST_FRACTION_MIXED`

**In plain words:** Mixed number nearest to a number with a limited denominator.

**Call:** `=NUMCONV.BEST_FRACTION_MIXED(value, maxDenominator)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | Finite number. | see meaning |
| maxDenominator | number | none | Largest denominator, whole number from 1 to 2^53. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `BEST_FRACTION_VALUE`

**In plain words:** Numeric value of the fraction nearest to a number with a limited denominator.

**Call:** `=NUMCONV.BEST_FRACTION_VALUE(value, maxDenominator)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | Finite number. | see meaning |
| maxDenominator | number | none | Largest denominator, whole number from 1 to 2^53. | see meaning |

**Result:** A number.

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `BEST_FRACTION_EXACT`

**In plain words:** Fraction nearest to a ratio of two whole numbers with a limited denominator.

**Call:** `=NUMCONV.BEST_FRACTION_EXACT(num, den, maxDenominator)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| num | number | none | Numerator, whole number, absolute value up to 2^53. | see meaning |
| den | number | none | Denominator, whole number from 1 to 2^53. | see meaning |
| maxDenominator | number | none | Largest denominator, whole number from 1 to 2^53. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `BEST_FRACTION_TEXT`

**In plain words:** Fraction nearest to the exact value of a decimal text, with a limited denominator.

**Call:** `=NUMCONV.BEST_FRACTION_TEXT(text, maxDenominator)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | Decimal number as text. | see meaning |
| maxDenominator | number | none | Largest denominator, whole number from 1 to 2^53. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `NEAREST_FRACTION_OF`

**In plain words:** Nearest multiple of 1/denominator, as a mixed number.

**Call:** `=NUMCONV.NEAREST_FRACTION_OF(value, denominator)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | Finite number. | see meaning |
| denominator | number | none | Whole number from 1 to 2^53, for example 16. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `NEAREST_FRACTION_ERROR`

**In plain words:** Number minus its nearest multiple of 1/denominator.

**Call:** `=NUMCONV.NEAREST_FRACTION_ERROR(value, denominator)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | Finite number. | see meaning |
| denominator | number | none | Whole number from 1 to 2^53. | see meaning |

**Result:** A number.

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `WRITE_MIXED`

**In plain words:** Mixed number text of a ratio of two whole numbers.

**Call:** `=NUMCONV.WRITE_MIXED(num, den)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| num | number | none | Numerator, whole number, absolute value up to 2^53. | see meaning |
| den | number | none | Denominator, whole number from 1 to 2^53. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `WRITE_FRACTION`

**In plain words:** Fraction text of a ratio of two whole numbers, in lowest terms.

**Call:** `=NUMCONV.WRITE_FRACTION(num, den)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| num | number | none | Numerator, whole number, absolute value up to 2^53. | see meaning |
| den | number | none | Denominator, whole number from 1 to 2^53. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `PARSE_FRACTION`

**In plain words:** Fraction of a text such as "3/4", "2 5/16" or "2½".

**Call:** `=NUMCONV.PARSE_FRACTION(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | Fraction or mixed number as text. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `PARSE_FRACTION_VALUE`

**In plain words:** Numeric value of a fraction text such as "2 5/16".

**Call:** `=NUMCONV.PARSE_FRACTION_VALUE(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | Fraction or mixed number as text. | see meaning |

**Result:** A number.

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `IS_TERMINATING_DECIMAL`

**In plain words:** Tells if 1/den has a finite decimal form.

**Call:** `=NUMCONV.IS_TERMINATING_DECIMAL(den)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| den | number | none | Denominator, whole number from 0 to 2^53. | see meaning |

**Result:** TRUE or FALSE.

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `DECIMAL_DIGITS_NEEDED`

**In plain words:** Decimal places of 1/den.

**Call:** `=NUMCONV.DECIMAL_DIGITS_NEEDED(den)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| den | number | none | Denominator with only the prime factors 2 and 5, up to 2^53. | see meaning |

**Result:** A number.

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `FRACTION_TO_DECIMAL_TEXT`

**In plain words:** Decimal text of a ratio of two whole numbers. The text does not say if it is exact.

**Call:** `=NUMCONV.FRACTION_TO_DECIMAL_TEXT(num, den, digits, rounding)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| num | number | none | Numerator, whole number, absolute value up to 2^53. | see meaning |
| den | number | none | Denominator, whole number from 1 to 2^53. | see meaning |
| digits | number | none | Decimal places, whole number from 0 to 100. | see meaning |
| rounding | text | none | "half-even", "half-up" or "toward-zero". An empty cell means "half-even". | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

### `WRITE_FEET_INCHES`

**In plain words:** Feet and inches text of a length in inches, to a fraction of an inch.

**Call:** `=NUMCONV.WRITE_FEET_INCHES(totalInches, denominator)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| totalInches | number | none | Length in inches, finite number. | see meaning |
| denominator | number | none | Whole number from 1 to 2^53, for example 16. | see meaning |

**Result:** Text, such as "2 5/16" or "22/7".

**Errors:** `#NUM!` when an input is outside its limits. `#VALUE!` when an input has the wrong type. Fix: use a value in range.

**Method:** Calls the wasm wrapper function of the same name.

## Errors

| Cell shows | Cause |
| --- | --- |
| `#NUM!` | The input breaks a rule: a wrong text, a number out of range, or a number that is not whole. |
| `#VALUE!` | The wrapper gives another kind: `length` (text too long), `overflow` (the value does not fit) or `other`. |

The hover message has the form `invalid input: <argument>` for `#NUM!`, and `<kind>: <argument>` for `#VALUE!`. The argument is the name of the input that failed.

## Number types

Excel passes numbers as double precision. A whole-number input is accepted up to 2^53 in absolute value. Results that can be larger than 2^53 are given as digit text, not as a number. `PARSE_ROMAN` gives a number.

## Accuracy

The add-in does no mathematics. Each function calls the wasm wrapper and gives the same result, bit for bit. The tests replay the shared fixture file `tests/fixtures/values.tsv` through the functions.

## Release notes

Nothing is published. The version is 0.1.0.

## Help

Read the error message in the cell hover text. It names the input that failed. For the idea of each function, read [the functions page](pages/functions.md).

## Technical notes

### How it works

- One shared runtime page (`excel/src/functions.html`) loads the wasm module and sets the engine. It then associates each function with its name.
- `excel/generated/functions.json` is generated from the JSDoc of `excel/src/functions.ts`. Do not edit it by hand.
- The Rust code is in the wasm wrapper in `wasm/js/`. The add-in keeps no mathematics.

### Build and sideload

These are owner steps. The gate does not run them. The URLs in the manifest are placeholders.

1. Run `node excel/tools/addin.mjs build target/excel/dist`.
2. Serve `target/excel/dist` over HTTPS on `localhost:3000`.
3. In Excel, use Insert > Add-ins > Upload My Add-in and choose the manifest.
4. The online `office-addin-manifest validate` is an owner check.

### Lint and tests

- The gate steps: `functions.json` check, `tsc --strict`, `eslint` and `prettier --check`, manifest check, the Node tests over the wasm file, and the add-in build.
- The host tool prefix: `npm install --prefix ~/.local/share/ricemath-js-tools typescript eslint typescript-eslint prettier @types/node`.
- An exception is written as `// eslint-disable-next-line <rule> -- <reason>`.
- Run the tests with `RICEMATH_NUMCONV_WASM=<wasm file> node --experimental-strip-types --test excel/tests/*.test.ts`.

## Example

The example `excel/examples/example.ts` takes the wasm file as its first argument. It prints cells as Excel shows them. Its output:

<!-- expected output of excel/examples/example.ts -->

```text
=NUMCONV.WRITE_ROMAN(1994)                         MCMXCIV
=NUMCONV.PARSE_ROMAN(A1)  [A1 = MCMXCIV]           1994.00000000
=NUMCONV.WRITE_CARDINAL(-121)                      minus one hundred twenty-one
=NUMCONV.WRITE_ORDINAL_NUMBER(21)                  21st
=NUMCONV.WRITE_RADIX(255, 16)                      ff
=NUMCONV.WRITE_ROMAN(4000)                         #NUM! invalid input: value
=NUMCONV.PARSE_RADIX(A2, 36)  [A2 = 30 times z]    #VALUE! overflow: parse_radix
```

Its source:

```ts
import { readFileSync } from "node:fs";
import * as wrapper from "../../wasm/js/index.js";
import { setEngine } from "../src/engine.ts";
import * as fns from "../src/functions.ts";

/** Shows a cell as Excel shows it: a value, or an error code with its message. */
function cell(formula: string, run: () => string | number): string {
  try {
    const value = run();
    const shown = typeof value === "number" ? value.toPrecision(12) : value;
    return `${formula.padEnd(50)} ${shown}`;
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : String(error);
    return `${formula.padEnd(50)} ${message}`;
  }
}

const path = process.argv[2];
if (path === undefined || path === "") {
  throw new Error("usage: node --experimental-strip-types example.ts <numconv.wasm>");
}
wrapper.initSync(readFileSync(path));
setEngine({ f64: wrapper });

const rows: readonly string[] = [
  cell("=NUMCONV.WRITE_ROMAN(1994)", () => fns.writeRoman(1994)),
  cell("=NUMCONV.PARSE_ROMAN(A1)  [A1 = MCMXCIV]", () => fns.parseRoman("MCMXCIV")),
  cell("=NUMCONV.WRITE_CARDINAL(-121)", () => fns.writeCardinal(-121)),
  cell("=NUMCONV.WRITE_ORDINAL_NUMBER(21)", () => fns.writeOrdinalNumber(21)),
  cell("=NUMCONV.WRITE_RADIX(255, 16)", () => fns.writeRadix(255, 16)),
  cell("=NUMCONV.WRITE_ROMAN(4000)", () => fns.writeRoman(4000)),
  cell("=NUMCONV.PARSE_RADIX(A2, 36)  [A2 = 30 times z]", () => fns.parseRadix("z".repeat(30), 36)),
];
for (const row of rows) {
  console.log(row);
}
```

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
