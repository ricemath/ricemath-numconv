# Excel XLL

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

The XLL is an Excel add-in file for Windows desktop. It gives Excel twelve functions in the namespace `NUMCONV`. They turn whole numbers into text and text back into whole numbers: Roman numerals, English number names, and digits in many bases. For the idea of each function, see [the functions page](pages/functions.md).

The XLL is for 64-bit Excel for Windows only. It is not signed and it is not published.

## Which route

- The [Office.js add-in](excel.md) works in Excel for the web, Mac and Windows.
- The XLL works in Windows desktop Excel only. It needs no web server. It is faster on large sheets.
- Both use the same names `NUMCONV.<ID>`. Load only one of them.

## Install

Do these steps by hand on your computer. The add-in is never code-signed.

1. Build the file (see Build) or get the file from the maker of this library: `ricemath_numconv.xll`.
2. Copy the file to a trusted folder.
3. Right-click the downloaded file. Choose Properties. Tick **Unblock** and choose OK. Windows SmartScreen or Excel can warn about an unsigned add-in. The Unblock step removes the warning for this file.
4. In Excel choose File > Options > Add-ins. At Manage choose Excel Add-ins, then Go, then Browse. Choose the file and choose OK.

The build has no signing step and no certificate placeholder.

## Quick start

Type these formulas in a cell:

```text
=NUMCONV.WRITE_ROMAN(1994)
=NUMCONV.WRITE_ROMAN(4000)
```

The first cell shows `MCMXCIV`. The second cell shows the error `#NUM!`.

## Functions

| Excel name | Arguments | Result | C function |
| --- | --- | --- | --- |
| `NUMCONV.PARSE_CARDINAL` | text | number | `rm_numconv_parse_cardinal` |
| `NUMCONV.WRITE_RADIX` | value, base | text | `rm_numconv_write_radix` |
| `NUMCONV.PARSE_RADIX` | text, base | number | `rm_numconv_parse_radix` |
| `NUMCONV.WRITE_NEGATIVE_RADIX` | value, base | text | `rm_numconv_write_negative_radix` |
| `NUMCONV.PARSE_NEGATIVE_RADIX` | text, base | number | `rm_numconv_parse_negative_radix` |
| `NUMCONV.WRITE_BALANCED_TERNARY` | value | text | `rm_numconv_write_balanced_ternary` |
| `NUMCONV.PARSE_BALANCED_TERNARY` | text | number | `rm_numconv_parse_balanced_ternary` |
| `NUMCONV.WRITE_ROMAN` | value | text | `rm_numconv_write_roman` |
| `NUMCONV.PARSE_ROMAN` | text | number | `rm_numconv_parse_roman` |
| `NUMCONV.WRITE_CARDINAL` | value | text | `rm_numconv_write_cardinal` |
| `NUMCONV.WRITE_ORDINAL` | value | text | `rm_numconv_write_ordinal` |
| `NUMCONV.WRITE_ORDINAL_NUMBER` | value | text | `rm_numconv_write_ordinal_number` |
| `NUMCONV.DECIMAL_TEXT_TO_FRACTION` | text | text | `rm_numconv_decimal_text_to_fraction` |
| `NUMCONV.FLOAT_TO_FRACTION_EXACT` | value | text | `rm_numconv_float_to_fraction_exact` |
| `NUMCONV.BEST_FRACTION` | value, limit | text | `rm_numconv_best_fraction` |
| `NUMCONV.BEST_FRACTION_EXACT` | num, den, limit | text | `rm_numconv_best_fraction_exact` |
| `NUMCONV.BEST_FRACTION_TEXT` | text, limit | text | `rm_numconv_best_fraction_text` |
| `NUMCONV.NEAREST_FRACTION_OF` | value, limit | text | `rm_numconv_nearest_fraction_of` |
| `NUMCONV.NEAREST_FRACTION_ERROR` | value, limit | number | `rm_numconv_nearest_fraction_error` |
| `NUMCONV.WRITE_MIXED` | num, den | text | `rm_numconv_write_mixed` |
| `NUMCONV.WRITE_FRACTION` | num, den | text | `rm_numconv_write_fraction` |
| `NUMCONV.PARSE_FRACTION` | text | text | `rm_numconv_parse_fraction` |
| `NUMCONV.IS_TERMINATING_DECIMAL` | den | number | `rm_numconv_is_terminating_decimal` |
| `NUMCONV.DECIMAL_DIGITS_NEEDED` | den | number | `rm_numconv_decimal_digits_needed` |
| `NUMCONV.FRACTION_TO_DECIMAL_TEXT` | num, den, digits, rounding | text | `rm_numconv_fraction_to_decimal_text` |
| `NUMCONV.WRITE_FEET_INCHES` | inches, limit | text | `rm_numconv_write_feet_inches` |

Enum numbers: a base is a whole number from 2 to 36. The C function reads it as a digit count.

### `PARSE_CARDINAL`

**In plain words:** Reads an English number name and gives its value.

**Call:** `=NUMCONV.PARSE_CARDINAL(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | English cardinal name, such as "forty-two" | exact lower-case form |

**Result:** The value as a number.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.PARSE_CARDINAL("forty-two")` shows `42`.

**Method:** Calls `rm_numconv_parse_cardinal` of the C library.

### `WRITE_RADIX`

**In plain words:** Writes a whole number as digits in a base.

**Call:** `=NUMCONV.WRITE_RADIX(value, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | count | whole number | absolute value at most 2^53 |
| base | number | digit count | base of the digits | whole number from 2 to 36 |

**Result:** The digits as text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.WRITE_RADIX(255, 16)` shows `ff`.

**Method:** Calls `rm_numconv_write_radix` of the C library.

### `PARSE_RADIX`

**In plain words:** Reads digits in a base and gives the whole number.

**Call:** `=NUMCONV.PARSE_RADIX(text, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | digits | valid digits of the base |
| base | number | digit count | base of the digits | whole number from 2 to 36 |

**Result:** The value as a number.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.PARSE_RADIX("ff", 16)` shows `255`.

**Method:** Calls `rm_numconv_parse_radix` of the C library.

### `WRITE_NEGATIVE_RADIX`

**In plain words:** Writes a whole number in a negative base.

**Call:** `=NUMCONV.WRITE_NEGATIVE_RADIX(value, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | count | whole number | absolute value at most 2^53 |
| base | number | digit count | size of the negative base | whole number from 2 to 36 |

**Result:** The digits as text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.WRITE_NEGATIVE_RADIX(255, 2)` shows `100000011`.

**Method:** Calls `rm_numconv_write_negative_radix` of the C library.

### `PARSE_NEGATIVE_RADIX`

**In plain words:** Reads digits in a negative base and gives the whole number.

**Call:** `=NUMCONV.PARSE_NEGATIVE_RADIX(text, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | digits | valid digits of the base |
| base | number | digit count | size of the negative base | whole number from 2 to 36 |

**Result:** The value as a number.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.PARSE_NEGATIVE_RADIX("11011", 2)` shows `7`.

**Method:** Calls `rm_numconv_parse_negative_radix` of the C library.

### `WRITE_BALANCED_TERNARY`

**In plain words:** Writes a whole number in balanced ternary.

**Call:** `=NUMCONV.WRITE_BALANCED_TERNARY(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | count | whole number | absolute value at most 2^53 |

**Result:** The digits as text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.WRITE_BALANCED_TERNARY(42)` shows `+---0`.

**Method:** Calls `rm_numconv_write_balanced_ternary` of the C library.

### `PARSE_BALANCED_TERNARY`

**In plain words:** Reads balanced ternary digits and gives the whole number.

**Call:** `=NUMCONV.PARSE_BALANCED_TERNARY(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | digits | only the signs +, 0 and - |

**Result:** The value as a number.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.PARSE_BALANCED_TERNARY("+0-")` shows `8`.

**Method:** Calls `rm_numconv_parse_balanced_ternary` of the C library.

### `WRITE_ROMAN`

**In plain words:** Writes a whole number as a Roman numeral.

**Call:** `=NUMCONV.WRITE_ROMAN(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | count | whole number | 1 to 3999 |

**Result:** The numeral as text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.WRITE_ROMAN(1994)` shows `MCMXCIV`.

**Method:** Calls `rm_numconv_write_roman` of the C library.

### `PARSE_ROMAN`

**In plain words:** Reads a Roman numeral and gives its value.

**Call:** `=NUMCONV.PARSE_ROMAN(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | Roman numeral | canonical upper-case form |

**Result:** The value as a number.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.PARSE_ROMAN("XLII")` shows `42`.

**Method:** Calls `rm_numconv_parse_roman` of the C library.

### `WRITE_CARDINAL`

**In plain words:** Writes a whole number as English words.

**Call:** `=NUMCONV.WRITE_CARDINAL(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | count | whole number | absolute value at most 2^53 |

**Result:** The words as text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.WRITE_CARDINAL(42)` shows `forty-two`.

**Method:** Calls `rm_numconv_write_cardinal` of the C library.

### `WRITE_ORDINAL`

**In plain words:** Writes a whole number as an English ordinal.

**Call:** `=NUMCONV.WRITE_ORDINAL(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | count | whole number | 0 to 2^53 |

**Result:** The ordinal as text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.WRITE_ORDINAL(42)` shows `forty-second`.

**Method:** Calls `rm_numconv_write_ordinal` of the C library.

### `WRITE_ORDINAL_NUMBER`

**In plain words:** Writes a whole number with its ordinal suffix.

**Call:** `=NUMCONV.WRITE_ORDINAL_NUMBER(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | count | whole number | 0 to 2^53 |

**Result:** The number and suffix as text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.WRITE_ORDINAL_NUMBER(21)` shows `21st`.

**Method:** Calls `rm_numconv_write_ordinal_number` of the C library.

### `DECIMAL_TEXT_TO_FRACTION`

**In plain words:** Writes a decimal text as an exact fraction in lowest terms.

**Call:** `=NUMCONV.DECIMAL_TEXT_TO_FRACTION(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | decimal such as 0.125 | valid decimal text |

**Result:** text n/d.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.DECIMAL_TEXT_TO_FRACTION("0.125")` shows `1/8`.

**Method:** Calls `rm_numconv_decimal_text_to_fraction` of the C library.

### `FLOAT_TO_FRACTION_EXACT`

**In plain words:** Writes the exact value of a number as a fraction in lowest terms.

**Call:** `=NUMCONV.FLOAT_TO_FRACTION_EXACT(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | finite number | the exact fraction must fit in 128 bits |

**Result:** text n/d.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.FLOAT_TO_FRACTION_EXACT(0.5)` shows `1/2`.

**Method:** Calls `rm_numconv_float_to_fraction_exact` of the C library.

### `BEST_FRACTION`

**In plain words:** Finds the fraction nearest to a number with a denominator of at most limit.

**Call:** `=NUMCONV.BEST_FRACTION(value, limit)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | finite number | none |
| limit | number | count | largest denominator | 1 to 2^53 |

**Result:** text n/d.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.BEST_FRACTION(0.75, 10)` shows `3/4`.

**Method:** Calls `rm_numconv_best_fraction` of the C library.

### `BEST_FRACTION_EXACT`

**In plain words:** Finds the fraction nearest to num/den with a denominator of at most limit.

**Call:** `=NUMCONV.BEST_FRACTION_EXACT(num, den, limit)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| num | number | count | numerator | whole number, at most 2^53 in size |
| den | number | count | denominator | 1 to 2^53 |
| limit | number | count | largest denominator | 1 to 2^53 |

**Result:** text n/d.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Method:** Calls `rm_numconv_best_fraction_exact` of the C library.

### `BEST_FRACTION_TEXT`

**In plain words:** Finds the fraction nearest to a decimal text with a denominator of at most limit.

**Call:** `=NUMCONV.BEST_FRACTION_TEXT(text, limit)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | decimal text | none |
| limit | number | count | largest denominator | 1 to 2^53 |

**Result:** text n/d.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.BEST_FRACTION_TEXT("0.125", 100)` shows `1/8`.

**Method:** Calls `rm_numconv_best_fraction_text` of the C library.

### `NEAREST_FRACTION_OF`

**In plain words:** Splits a number into a whole part and the nearest fraction for a fixed denominator.

**Call:** `=NUMCONV.NEAREST_FRACTION_OF(value, limit)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | none | finite number | none |
| limit | number | count | denominator | 1 to 2^53 |

**Result:** text: whole num/den.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Method:** Calls `rm_numconv_nearest_fraction_of` of the C library.

### `NEAREST_FRACTION_ERROR`

**In plain words:** Gives the distance of a number to the nearest fraction with a fixed denominator.

**Call:** `=NUMCONV.NEAREST_FRACTION_ERROR(value, limit)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| value | number | same as result | finite number | none |
| limit | number | count | denominator | 1 to 2^53 |

**Result:** number.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.NEAREST_FRACTION_ERROR(0.5, 4)` shows `0`.

**Method:** Calls `rm_numconv_nearest_fraction_error` of the C library.

### `WRITE_MIXED`

**In plain words:** Writes num/den as a mixed number.

**Call:** `=NUMCONV.WRITE_MIXED(num, den)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| num | number | count | numerator | whole number, at most 2^53 in size |
| den | number | count | denominator | 1 to 2^53 |

**Result:** text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.WRITE_MIXED(7, 2)` shows `3 1/2`.

**Method:** Calls `rm_numconv_write_mixed` of the C library.

### `WRITE_FRACTION`

**In plain words:** Writes num/den as a fraction in lowest terms.

**Call:** `=NUMCONV.WRITE_FRACTION(num, den)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| num | number | count | numerator | whole number, at most 2^53 in size |
| den | number | count | denominator | 1 to 2^53 |

**Result:** text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.WRITE_FRACTION(3, 4)` shows `3/4`.

**Method:** Calls `rm_numconv_write_fraction` of the C library.

### `PARSE_FRACTION`

**In plain words:** Reads a fraction, a mixed number or a vulgar fraction from a text.

**Call:** `=NUMCONV.PARSE_FRACTION(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| text | text | none | text such as 1 1/2 | valid fraction text |

**Result:** text n/d.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.PARSE_FRACTION("1 1/2")` shows `3/2`.

**Method:** Calls `rm_numconv_parse_fraction` of the C library.

### `IS_TERMINATING_DECIMAL`

**In plain words:** Gives 1 when 1/den has a finite decimal, else 0.

**Call:** `=NUMCONV.IS_TERMINATING_DECIMAL(den)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| den | number | count | denominator | 1 to 2^53 |

**Result:** number.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.IS_TERMINATING_DECIMAL(8)` shows `1`.

**Method:** Calls `rm_numconv_is_terminating_decimal` of the C library.

### `DECIMAL_DIGITS_NEEDED`

**In plain words:** Gives the digits after the point that 1/den needs.

**Call:** `=NUMCONV.DECIMAL_DIGITS_NEEDED(den)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| den | number | count | denominator | 1 to 2^53 |

**Result:** number.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.DECIMAL_DIGITS_NEEDED(8)` shows `3`.

**Method:** Calls `rm_numconv_decimal_digits_needed` of the C library.

### `FRACTION_TO_DECIMAL_TEXT`

**In plain words:** Writes num/den as a decimal text with a fixed number of digits.

**Call:** `=NUMCONV.FRACTION_TO_DECIMAL_TEXT(num, den, digits, rounding)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| num | number | count | numerator | whole number |
| den | number | count | denominator | 1 to 2^53 |
| digits | number | count | digits after the point | none |
| rounding | number | none | 0 half even, 1 half up, 2 toward zero | 0 to 2 |

**Result:** text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Example:** `=NUMCONV.FRACTION_TO_DECIMAL_TEXT(1, 8, 3, 0)` shows `0.125`.

**Method:** Calls `rm_numconv_fraction_to_decimal_text` of the C library.

### `WRITE_FEET_INCHES`

**In plain words:** Writes a length in inches as feet, inches and a fraction.

**Call:** `=NUMCONV.WRITE_FEET_INCHES(inches, limit)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| inches | number | inch | length | none |
| limit | number | count | denominator | 1 to 2^53 |

**Result:** text.

**Errors:** `#NUM!` when the input is not valid. Fix: use a value inside the limits. `#VALUE!` when the argument has the wrong type. Fix: use a number or a text as the table says.

**Method:** Calls `rm_numconv_write_feet_inches` of the C library.

## Errors

- `#NUM!`: the input is not valid for the function, or a whole number is above 2^53.
- `#VALUE!`: the argument has the wrong type.

## Number types

Excel numbers are double precision. A whole-number input is at most 2^53 in absolute value. A result number is exact in that range.

## Accuracy

The XLL gives the same bits as the C library for each valid input.

## Release notes

- First version: twelve functions. Not signed and not published.
- Fractions: fourteen functions for fractions and mixed numbers. A fraction cell is text. A number above 2^53 is not valid input.

## Help

Read the other documents in this folder, or visit https://justanyone.com.

## Example

These calls show three UDFs of different modules and one error case.

<!-- expected output of the XLL harness example -->
```text
=NUMCONV.WRITE_ROMAN(1994) -> MCMXCIV
=NUMCONV.WRITE_RADIX(255, 16) -> ff
=NUMCONV.PARSE_CARDINAL("forty-two") -> 42
=NUMCONV.WRITE_ROMAN(4000) -> #NUM!
```

## Technical notes

For the example and its accuracy checks:
The harness checks this for every test fixture.

The harness calls three UDFs of different modules and one error case. It prints numbers with 12 significant digits. The harness compares its output with this block.

### Build

Run `tools/gate.sh`. It builds the C library for `x86_64-pc-windows-gnu`, then compiles `excel-xll/src/xll.c` with mingw-w64 and `-Werror`. The output is `target/xll/ricemath_numconv.xll`.

### The declarations

The file `excel-xll/src/xll_abi.h` holds the Excel C API declarations. They are our own text, written from the public reference. No Microsoft SDK file is in the tree and none is fetched. We chose this to keep the licence clean. Size checks in the source pin the layout of each structure.

### Lint and tests

- gcc flags: `-std=c11 -O2 -Wall -Wextra -Wpedantic -Werror -Wconversion` and more (see `tools/gate.sh`).
- `clang-tidy` and `cppcheck` check the source.
- The wine harness `excel-xll/tests/harness.c` plays the part of Excel. It loads the XLL, checks the registration and calls each UDF. It replays every fixture row. `excel-xll/tests/docs.c` checks this document.
- The wine prefix is `target/xll/wine`. The DLL overrides are `WINEDLLOVERRIDES="mscoree,mshtml="`.
- A lint exception is written as `// NOLINT(<check>): <reason>` or `// cppcheck-suppress <id> ; <reason>`.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
