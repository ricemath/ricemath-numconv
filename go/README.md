# Go library

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

This library turns whole numbers and fractions into text and text back into numbers. It writes Roman numerals, English number names, digits in many bases, and mixed numbers. The Go package `numconv` is a pure Go port of every function of the Rust crate.

## Status

| Part | Content | State |
| --- | --- | --- |
| 1 | Package, errors, bounds, fixture reader | done |
| 2 | Replay helper and the 12 whole-number functions | done |
| 3 | This document, the example and the README line | done |
| 4 | cgo package | done |
| 5 | 14 fraction and mixed-number functions | done |

## Install

- Module path: `ricemath.com/numconv`. Package: `numconv`.
- Go 1.24 or newer. The package uses the standard library only.
- Use the package from a clone. Add a `replace` line to your `go.mod`:

```text
require ricemath.com/numconv v0.1.0
replace ricemath.com/numconv => ../ricemath-numconv/go
```

## Quick start

This code reads English number words. It shows the success path:

```go
value, err := numconv.ParseCardinal("minus one hundred twenty-one")
if err != nil {
	fmt.Println("error:", err)
	return
}
fmt.Printf("value = %s\n", value.String())
```

This code shows the error path. `ParseRoman` refuses `IIII`:

```go
_, err := numconv.ParseRoman("IIII")
var bad *numconv.InvalidInputError
fmt.Printf("is invalid input: %t\n", errors.Is(err, numconv.ErrInvalidInput))
if errors.As(err, &bad) {
	fmt.Printf("name = %s\n", bad.Name)
	fmt.Printf("text = %s\n", err.Error())
}
```

This code finds the nearest fraction to pi with a denominator of at most 10 (from `go/fraction_example_test.go`, prints `22/7`):

```go
f, err := numconv.BestFraction(math.Pi, 10)
if err != nil {
	fmt.Println("error:", err)
	return
}
fmt.Printf("%s/%s\n", f.Num, f.Den)
```

## Functions

| Rust function | Go function | Go signature |
| --- | --- | --- |
| `write_roman` | `WriteRoman` | `(value uint16, out io.Writer) error` |
| `parse_roman` | `ParseRoman` | `(text string) (uint16, error)` |
| `write_cardinal` | `WriteCardinal` | `(value *big.Int, out []byte) (string, error)` |
| `write_ordinal` | `WriteOrdinal` | `(value *big.Int, out []byte) (string, error)` |
| `write_ordinal_number` | `WriteOrdinalNumber` | `(value *big.Int, out []byte) (string, error)` |
| `parse_cardinal` | `ParseCardinal` | `(text string) (*big.Int, error)` |
| `write_radix` | `WriteRadix` | `(value *big.Int, base uint32, out []byte) (string, error)` |
| `parse_radix` | `ParseRadix` | `(text string, base uint32) (*big.Int, error)` |
| `write_negative_radix` | `WriteNegativeRadix` | `(value *big.Int, base uint32, out []byte) (string, error)` |
| `parse_negative_radix` | `ParseNegativeRadix` | `(text string, base uint32) (*big.Int, error)` |
| `write_balanced_ternary` | `WriteBalancedTernary` | `(value *big.Int, out []byte) (string, error)` |
| `parse_balanced_ternary` | `ParseBalancedTernary` | `(text string) (*big.Int, error)` |
| `decimal_text_to_fraction` | `DecimalTextToFraction` | `(text string) (Fraction, error)` |
| `float_to_fraction_exact` | `FloatToFractionExact` | `(x float64) (Fraction, error)` |
| `best_fraction` | `BestFraction` | `(x float64, maxDenominator uint64) (Fraction, error)` |
| `best_fraction_exact` | `BestFractionExact` | `(num, den *big.Int, maxDenominator uint64) (Fraction, error)` |
| `best_fraction_text` | `BestFractionText` | `(text string, maxDenominator uint64) (Fraction, error)` |
| `nearest_fraction_of` | `NearestFractionOf` | `(x float64, denominator uint64) (Mixed, error)` |
| `nearest_fraction_error` | `NearestFractionError` | `(x float64, denominator uint64) (float64, error)` |
| `write_mixed` | `WriteMixed` | `(num, den *big.Int) (string, error)` |
| `write_fraction` | `WriteFraction` | `(num, den *big.Int) (string, error)` |
| `parse_fraction` | `ParseFraction` | `(text string) (Fraction, error)` |
| `is_terminating_decimal` | `IsTerminatingDecimal` | `(den *big.Int) bool` |
| `decimal_digits_needed` | `DecimalDigitsNeeded` | `(den *big.Int) (uint, error)` |
| `fraction_to_decimal_text` | `FractionToDecimalText` | `(num, den *big.Int, digits int, rounding Rounding) (string, bool, error)` |
| `write_feet_inches` | `WriteFeetInches` | `(totalInches float64, denominator uint64) (string, error)` |

Rust `i128` and `u128` become `*big.Int`. The Go code checks the range. Rust `Error` becomes the types in [Errors](#errors). Whole-number values have no unit; `WriteFeetInches` takes inches.

Each writer that takes `out []byte` returns text that is the start of `out`. If `out` is too short, the writer gives a `*LengthError` and `out` stays unchanged. Fraction writers return a `string` directly.

### `WriteRoman`

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Call:** `numconv.WriteRoman(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `uint16` | none | The number | 1 to 3999 |
| `out` | `io.Writer` | none | Where the text goes | Must not fail |

**Result:** none. The text goes to `out`, in upper case.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `value` | The value is 0 or above 3999 | Use 1 to 3999 |
| `*WriteError` | The writer reported an error | Check the writer |

**Example:**

```go
_ = numconv.WriteRoman(1994, os.Stdout)
```

Printed output: `MCMXCIV`

**Method:** The greedy method with a fixed table of parts.

### `ParseRoman`

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Call:** `numconv.ParseRoman(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | A Roman numeral in upper case | Standard form, `I` to `MMMCMXCIX` |

**Result:** a `uint16`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `text` | The text is not standard, for example `IIII` or `IC` | Use the standard form |

**Example:**

```go
value, _ := numconv.ParseRoman("MCMXCIV")
fmt.Println(value)
```

Printed output: `1994`

**Method:** It adds the parts, writes the sum again with `WriteRoman` and compares the two texts.

### `WriteCardinal`

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Call:** `numconv.WriteCardinal(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The number | 128 signed bits |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the words, in the short scale, without `and`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteCardinal(big.NewInt(-121), make([]byte, 200))
fmt.Println(text)
```

Printed output: `minus one hundred twenty-one`

**Method:** Groups of one thousand, each with its scale name through undecillion.

### `WriteOrdinal`

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Call:** `numconv.WriteOrdinal(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The position | 0 to 2^128-1 |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the words.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `value` | The value is outside the range | Use 0 to 2^128-1 |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteOrdinal(big.NewInt(21), make([]byte, 200))
fmt.Println(text)
```

Printed output: `twenty-first`

**Method:** The cardinal words, with the last word changed to its ordinal form.

### `WriteOrdinalNumber`

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Call:** `numconv.WriteOrdinalNumber(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The position | 0 to 2^128-1 |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the digits and the suffix.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `value` | The value is outside the range | Use 0 to 2^128-1 |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteOrdinalNumber(big.NewInt(21), make([]byte, 200))
fmt.Println(text)
```

Printed output: `21st`

**Method:** The decimal digits, then `th` for 11 to 13 modulo 100, otherwise `st`, `nd` or `rd` for a last digit of 1, 2 or 3, otherwise `th`.

### `ParseCardinal`

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Call:** `numconv.ParseCardinal(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | English number words, for example `minus one hundred twenty-one` | The exact form that `WriteCardinal` writes; the value must fit in 128 signed bits |

**Result:** a `*big.Int`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `text` | The text is not in the standard form | Use lowercase words, single spaces, no `and` |
| `*OverflowError` | The value does not fit in 128 signed bits | Use a smaller number |

**Example:**

```go
value, _ := numconv.ParseCardinal("minus one hundred twenty-one")
fmt.Println(value)
```

Printed output: `-121`

**Method:** The sum of group × 1000^k, with the sign of the prefix. Each step is range checked.

### `WriteRadix`

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Call:** `numconv.WriteRadix(value, base, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The number | 128 signed bits |
| `base` | `uint32` | none | The base | 2 to 36 |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the text, in lower case.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `base` | The base is not from 2 to 36 | Use a base from 2 to 36 |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteRadix(big.NewInt(255), 16, make([]byte, 200))
fmt.Println(text)
```

Printed output: `ff`

**Method:** Repeated division by the base.

### `ParseRadix`

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Call:** `numconv.ParseRadix(text, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | Digits, in either case, with an optional sign | Digits below the base |
| `base` | `uint32` | none | The base | 2 to 36 |

**Result:** a `*big.Int`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `base` or `text` | Bad base, or a digit that the base does not permit | Check the base and the digits |
| `*OverflowError` | The value does not fit in 128 signed bits | Use fewer digits |

**Example:**

```go
value, _ := numconv.ParseRadix("ff", 16)
fmt.Println(value)
```

Printed output: `255`

**Method:** Horner steps with a range check on each step.

### `WriteNegativeRadix`

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Call:** `numconv.WriteNegativeRadix(value, base, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The number | 128 signed bits |
| `base` | `uint32` | none | The size of the negative base: 2 means base -2 | 2 to 36 |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the text, in lower case.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `base` | The base is not from 2 to 36 | Use a base from 2 to 36 |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteNegativeRadix(big.NewInt(-2), 2, make([]byte, 200))
fmt.Println(text)
```

Printed output: `10`

**Method:** Repeated division by the negative base, with a non-negative remainder.

### `ParseNegativeRadix`

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Call:** `numconv.ParseNegativeRadix(text, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | Digits | Digits below the base |
| `base` | `uint32` | none | The size of the negative base | 2 to 36 |

**Result:** a `*big.Int`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `base` or `text` | Bad base or bad digit | Check the base and the digits |
| `*OverflowError` | The value does not fit in 128 signed bits | Use fewer digits |

**Example:**

```go
value, _ := numconv.ParseNegativeRadix("110", 2)
fmt.Println(value)
```

Printed output: `2`

**Method:** Horner steps with the negative base and a range check on each step.

### `WriteBalancedTernary`

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Call:** `numconv.WriteBalancedTernary(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The number | 128 signed bits |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the text.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteBalancedTernary(big.NewInt(5), make([]byte, 200))
fmt.Println(text)
```

Printed output: `+--`

**Method:** Repeated Euclidean division by 3. A remainder of 2 gives `-` and carries 1.

### `ParseBalancedTernary`

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Call:** `numconv.ParseBalancedTernary(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | Digits `-`, `0` and `+` | Only these digits |

**Result:** a `*big.Int`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `text` | A digit is not `-`, `0` or `+` | Use only these digits |
| `*OverflowError` | The value does not fit in 128 signed bits | Use fewer digits |

**Example:**

```go
value, _ := numconv.ParseBalancedTernary("+--")
fmt.Println(value)
```

Printed output: `5`

**Method:** Horner steps with base 3 and a range check on each step.

### `DecimalTextToFraction`

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Call:** `numconv.DecimalTextToFraction(text string) (Fraction, error)`

**Inputs:** `text` (`string`, no unit, decimal text with optional sign, point, and exponent).

**Result:** `Fraction` (`Num`, `Den *big.Int`) in lowest terms.

**Errors:** `*InvalidInputError` (`name: "text"`) for invalid text; `*OverflowError` if the reduced value does not fit.

### `FloatToFractionExact`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Call:** `numconv.FloatToFractionExact(x float64) (Fraction, error)`

**Inputs:** `x` (`float64`, no unit, finite).

**Result:** `Fraction` in lowest terms.

**Errors:** `*InvalidInputError` (`name: "x"`) for NaN or infinity; `*OverflowError` if the value does not fit.

### `BestFraction`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Call:** `numconv.BestFraction(x float64, maxDenominator uint64) (Fraction, error)`

**Inputs:** `x` (`float64`, no unit, finite), `maxDenominator` (`uint64`, no unit, at least 1).

**Result:** `Fraction` in lowest terms. Ties go to the smaller denominator.

**Errors:** `*InvalidInputError` (`name: "x"` or `"max_denominator"`); `*OverflowError`.

### `BestFractionExact`

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Call:** `numconv.BestFractionExact(num, den *big.Int, maxDenominator uint64) (Fraction, error)`

**Inputs:** `num` (`*big.Int`, no unit, 128 signed bits), `den` (`*big.Int`, no unit, 128 unsigned bits, at least 1), `maxDenominator` (`uint64`, no unit, at least 1).

**Result:** `Fraction` in lowest terms.

**Errors:** `*InvalidInputError` (`den` is 0, out of range, or `maxDenominator` is 0); `*OverflowError`.

### `BestFractionText`

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Call:** `numconv.BestFractionText(text string, maxDenominator uint64) (Fraction, error)`

**Inputs:** `text` (`string`, no unit, decimal text), `maxDenominator` (`uint64`, no unit, at least 1).

**Result:** `Fraction` in lowest terms.

**Errors:** `*InvalidInputError`; `*OverflowError`.

### `NearestFractionOf`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Call:** `numconv.NearestFractionOf(x float64, denominator uint64) (Mixed, error)`

**Inputs:** `x` (`float64`, no unit, finite), `denominator` (`uint64`, no unit, at least 1).

**Result:** `Mixed` (`Whole`, `Num`, `Den *big.Int`). `Num` has the sign of `x`.

**Errors:** `*InvalidInputError` (`x` not finite or `denominator` is 0); `*OverflowError`.

### `NearestFractionError`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Call:** `numconv.NearestFractionError(x float64, denominator uint64) (float64, error)`

**Inputs:** `x` (`float64`, no unit, finite), `denominator` (`uint64`, no unit, at least 1).

**Result:** `float64`, signed rounding error.

**Errors:** Same as `NearestFractionOf`.

### `WriteMixed`

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Call:** `numconv.WriteMixed(num, den *big.Int) (string, error)`

**Inputs:** `num` (`*big.Int`, no unit, 128 signed bits), `den` (`*big.Int`, no unit, 128 unsigned bits, at least 1).

**Result:** `string`, reduced mixed number text.

**Errors:** `*InvalidInputError` if `den` is 0 or an argument is outside 128-bit range.

### `WriteFraction`

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Call:** `numconv.WriteFraction(num, den *big.Int) (string, error)`

**Inputs:** `num` (`*big.Int`, no unit, 128 signed bits), `den` (`*big.Int`, no unit, 128 unsigned bits, at least 1).

**Result:** `string`, reduced fraction text.

**Errors:** `*InvalidInputError` if `den` is 0 or an argument is outside 128-bit range.

### `ParseFraction`

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Call:** `numconv.ParseFraction(text string) (Fraction, error)`

**Inputs:** `text` (`string`, no unit, fraction, mixed number, integer, or Unicode vulgar fraction).

**Result:** `Fraction` in lowest terms.

**Errors:** `*InvalidInputError` (`text` or `den`); `*OverflowError`.

### `IsTerminatingDecimal`

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Call:** `numconv.IsTerminatingDecimal(den *big.Int) bool`

**Inputs:** `den` (`*big.Int`, no unit, 128 unsigned bits, reduced denominator).

**Result:** `bool` (`false` for 0 or out-of-range values).

**Errors:** None.

### `DecimalDigitsNeeded`

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Call:** `numconv.DecimalDigitsNeeded(den *big.Int) (uint, error)`

**Inputs:** `den` (`*big.Int`, no unit, 128 unsigned bits, reduced denominator).

**Result:** `uint`, number of decimal places.

**Errors:** `*InvalidInputError` (`name: "den"`) if `den` is 0, out of range, or has a prime factor other than 2 and 5.

### `FractionToDecimalText`

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Call:** `numconv.FractionToDecimalText(num, den *big.Int, digits int, rounding Rounding) (string, bool, error)`

**Inputs:** `num` (`*big.Int`, no unit, 128 signed bits), `den` (`*big.Int`, no unit, 128 unsigned bits, at least 1), `digits` (`int`, no unit, 0 to 100), `rounding` (`Rounding`: `HalfEven`, `HalfUp`, or `TowardZero`).

**Result:** `(text string, exact bool)`.

**Errors:** `*InvalidInputError` (`den`, `digits`, or `rounding`); `*OverflowError`.

### `WriteFeetInches`

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Call:** `numconv.WriteFeetInches(totalInches float64, denominator uint64) (string, error)`

**Inputs:** `totalInches` (`float64`, unit: inches, finite), `denominator` (`uint64`, no unit, at least 1).

**Result:** `string`, feet and inches text.

**Errors:** Same as `NearestFractionOf`.

## Errors

There are 4 sentinel errors and 4 error types. Each type matches its sentinel with `errors.Is`. Use `errors.As` to read the fields.

| Sentinel | Type | Fields | Text (same as the Rust `Display`) |
| --- | --- | --- | --- |
| `ErrInvalidInput` | `*InvalidInputError` | `Name`, `Reason` | `<name>: <reason>` |
| `ErrLength` | `*LengthError` | `Name`, `Expected`, `Found` | `<name>: length <found>, expected <expected>` |
| `ErrOverflow` | `*OverflowError` | `Function` | `<function>: the value does not fit` |
| `ErrWrite` | `*WriteError` | none | `the writer reported an error` |

## Number types

The Go functions take the steps of the Rust code with the same integer and float types. Rust `i128` and `u128` become `*big.Int` with a range check. Rust `u16` is `uint16`, `u32` is `uint32`, `u64` is `uint64`, `f64` is `float64`, and a slice is a slice. The Go tests replay the same fixture rows as the Rust tests.

## Accuracy

All integer results and exact fractions are exact. `NearestFractionError` is accurate to about one unit in the last place of `x`.

## Tests

The Go tests replay the rows of `tests/fixtures/values.tsv` and `tests/fixtures/fraction.tsv`. The Go steps of `tools/gate.sh` run these commands:

- `gofumpt -l` and `goimports -l`: print nothing.
- `go vet ./...`
- `staticcheck ./...`
- `golangci-lint run ./...` with `go/.golangci.yml`
- `go test -race -count=1 ./...`
- Cross builds for linux/arm64, darwin/arm64, windows/amd64, js/wasm and big-endian linux/s390x.

## Example

The example code is in `go/example_test.go`. `go test` runs it. The test `TestDocsGoHoldsTheExample` keeps this document equal to it.

```go
value, err := numconv.ParseCardinal("minus one hundred twenty-one")
if err != nil {
	fmt.Println("error:", err)
	return
}
fmt.Printf("value = %s\n", value.String())
```

```go
_, err := numconv.ParseRoman("IIII")
var bad *numconv.InvalidInputError
fmt.Printf("is invalid input: %t\n", errors.Is(err, numconv.ErrInvalidInput))
if errors.As(err, &bad) {
	fmt.Printf("name = %s\n", bad.Name)
	fmt.Printf("text = %s\n", err.Error())
}
```

<!-- expected output of go/example_test.go -->

```text
value = -121
is invalid input: true
name = text
text = text: must be a standard Roman numeral from I to MMMCMXCIX
```

## cgo package

The optional package `numconvcgo` calls the Rust code itself through the C library. It has the 12 whole-number functions, with the same names and signatures as `numconv`, and the same error types.

- Import path: `ricemath.com/numconv/cgo`.
- It needs cgo and a C compiler. Build the static library first, from the repository root:

```sh
cargo build --release -p ricemath-numconv-capi
```

- The package links `target/release/libricemath_numconv_capi.a`. With `CGO_ENABLED=0` the package has no function (only its comment is built).
- It gives the exact results of the Rust code. A test checks every row of `tests/fixtures/values.tsv` against both packages: on every row the two results are equal.

Results of one run of `go test -bench . ./cgo/` (CPU: Intel Xeon E5-2699 v4):

| Benchmark | ns/op |
| --- | --- |
| `BenchmarkParseCardinalGo` | 91 |
| `BenchmarkParseCardinalCgo` | 738 |
| `BenchmarkWriteRadixGo` | 227 |
| `BenchmarkWriteRadixCgo` | 810 |

Each call into C costs time, and the package copies the values between `big.Int` and the C structs. For these short texts the pure Go package is faster. Use `numconv` by default. Use `numconvcgo` only when you need the Rust code itself, for example to run the same library as your C or Rust programs.

## Release notes

Parts 1 to 5 of the Go port are done. The package version is `0.1.0`.

## Help

Read the doc comment of each function with `go doc`. Report a fault with the input text and the error text.

## Technical notes

The package has no `require` line and no `go.sum`. The Rust code in `src/` is the reference for each rule.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
