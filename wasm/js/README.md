# @ricemath/numconv

**Languages:** [Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

Numbers as text and back. Roman numerals, English words for cardinal and ordinal numbers, digits in any base from 2 to 36, negative bases, balanced ternary, and exact fractions and mixed numbers.

The package is WebAssembly with a small JavaScript layer. It has no dependency. It works in Node and in web pages.

## Install

```sh
npm install @ricemath/numconv@0.1.0
```

If the registry does not have this version, build it from the source:

Build `numconv.wasm` and put it next to `index.js`:

```text
cargo build --release --target wasm32-unknown-unknown -p ricemath-numconv-wasm
cp target/wasm32-unknown-unknown/release/ricemath_numconv_wasm.wasm wasm/js/numconv.wasm
```

Then start the module once, before the first call.

## Example

Whole numbers:

```js
import { readFileSync } from "node:fs";
import { initSync, writeCardinal, writeRadix, parseRoman } from "@ricemath/numconv";

initSync(readFileSync(new URL(import.meta.resolve("@ricemath/numconv/numconv.wasm"))));
console.log(writeCardinal(1994n));
console.log(writeRadix(255n, 16));
console.log(parseRoman("MCMXCIV"));
```

Output:

```text
one thousand nine hundred ninety-four
ff
1994
```

Fractions and mixed numbers:

```js
import { readFileSync } from "node:fs";
import { initSync, bestFraction, writeMixed, writeFeetInches } from "@ricemath/numconv";

initSync(readFileSync(new URL(import.meta.resolve("@ricemath/numconv/numconv.wasm"))));
const f = bestFraction(Math.PI, 10);
console.log(`${f.num}/${f.den}`);
console.log(writeMixed(-37n, 16n));
console.log(writeFeetInches(63.44, 16));
```

Output:

```text
22/7
-2 5/16
5' 3 7/16"
```

In a web page, call `await init()`. It fetches `numconv.wasm` next to the module.

## Values

- Text is a `string`.
- A result that can be above 2^53 is a `bigint`. An input of that kind is a `bigint`; a safe integer `number` is also accepted.
- A Roman numeral value is a `number` from 1 to 3999.
- A fraction is `{ num: bigint, den: bigint }` (`Fraction`) in lowest terms.
- A mixed fraction is `{ whole: bigint, num: bigint, den: bigint }` (`MixedFraction`).
- A function keeps no state between calls, and gives its memory back after each call, also after an error.

## Number types

A function with a real number has a plain form that takes a `number`.
It can also have a `F32` form and a `Ratio` form. The list is `docs/number-forms.tsv`.

- `F32`: each real input is rounded to single precision with `Math.fround`. A finite value above the range of `f32` is an error. A real result is a single-precision `number`.
- `Ratio`: each real input is a `bigint` or `{ num, den }` with `bigint` parts. A part must fit in 64 bits. A zero denominator is an error. An integer that a `number` cannot hold exactly (such as 2^53 + 1) is an error. A result is `{ num, den }` in lowest terms.

```js
import { readFileSync } from "node:fs";
import { initSync, nearestFractionOfF32, nearestFractionOfRatio, bestFractionRatio, floatToFractionExactRatio } from "@ricemath/numconv";

initSync(readFileSync(new URL(import.meta.resolve("@ricemath/numconv/numconv.wasm"))));
const single = nearestFractionOfF32(2.3, 16n);
console.log(`${single.whole} ${single.num}/${single.den}`);
const ratio = nearestFractionOfRatio({ num: 23n, den: 10n }, 16n);
console.log(`${ratio.num}/${ratio.den}`);
const integer = bestFractionRatio(3n, 10n);
console.log(`${integer.num}/${integer.den}`);
try {
  floatToFractionExactRatio(2n ** 53n + 1n);
} catch (error) {
  console.log(error.kind, error.argument, error.reason);
}
```

Output:

```text
2 5/16
37/16
3/1
invalid x integer is not exact in f64
```

Functions with no such form: `decimalTextToFraction`, `bestFractionExact`, `bestFractionText`, `writeMixed`, `writeFraction`, `parseFraction`, `isTerminatingDecimal`, `decimalDigitsNeeded`, `fractionToDecimalText`, `writeFeetInches`, and all functions of Roman numerals, number words and radix digits. Their inputs are text or integers, or their forms need an allocation that this package does not do.

## Errors

Each function throws `NumconvError` (it extends `Error`). It has three fields:

- `kind`: `"invalid"` (the input breaks a rule), `"length"` (the text is too long), `"overflow"` (the value does not fit) or `"other"`.
- `argument`: the name of the argument.
- `reason`: the rule that the argument breaks.

```js
import { readFileSync } from "node:fs";
import { initSync, parseRoman } from "@ricemath/numconv";

initSync(readFileSync(new URL(import.meta.resolve("@ricemath/numconv/numconv.wasm"))));
try {
  parseRoman("IIII");
} catch (error) {
  console.log(error.kind, error.argument, error.reason);
}
```

Output:

```text
invalid text must be a standard Roman numeral from I to MMMCMXCIX
```

The message is `argument: reason`. Text input is at most 2048 bytes of UTF-8.

## Functions

| Function | Result |
| --- | --- |
| `init(source?)`, `initSync(bytes)` | Start the module. |
| `writeRoman(value)` | Roman numeral for 1 to 3999. |
| `parseRoman(text)` | The value of a strict Roman numeral, as a `number`. |
| `writeCardinal(value)` | English cardinal name of an i128 value. |
| `writeOrdinal(value)` | English ordinal name of a u128 value, such as "twenty-first". |
| `writeOrdinalNumber(value)` | Ordinal digits of a u128 value, such as "21st". |
| `parseCardinal(text)` | The value of the exact form that `writeCardinal` gives (no "and"), as a `bigint`. |
| `writeRadix(value, base)` | Digits of an i128 value in base 2 to 36. |
| `parseRadix(text, base)` | The value of digits in base 2 to 36, as a `bigint`. |
| `writeNegativeRadix(value, base)` | Digits in the negative base of size 2 to 36. |
| `parseNegativeRadix(text, base)` | The value of digits in a negative base, as a `bigint`. |
| `writeBalancedTernary(value)` | Balanced ternary with the signs `-`, `0` and `+`. |
| `parseBalancedTernary(text)` | The value of balanced ternary text, as a `bigint`. |
| `decimalTextToFraction(value)` | Exact `Fraction` of a decimal text. |
| `floatToFractionExact(x)` | Exact `Fraction` of a finite double. |
| `bestFraction(x, maxDenominator)` | Nearest `Fraction` to a double with denominator up to `maxDenominator`. |
| `bestFractionExact(num, den, maxDenominator)` | Nearest `Fraction` to `num/den` with denominator up to `maxDenominator`. |
| `bestFractionText(value, maxDenominator)` | Nearest `Fraction` to a decimal text with denominator up to `maxDenominator`. |
| `nearestFractionOf(x, denominator)` | `MixedFraction` rounded to `1/denominator`. |
| `nearestFractionError(x, denominator)` | Signed error `x - result` as a `number`. |
| `writeMixed(num, den)` | Mixed number text such as `"2 5/16"`. |
| `writeFraction(num, den)` | Fraction text in lowest terms such as `"-5/2"`. |
| `parseFraction(value)` | `Fraction` parsed from fraction, mixed number, integer, or vulgar fraction. |
| `isTerminatingDecimal(den)` | `boolean`, true when `1/den` has a finite decimal form. |
| `decimalDigitsNeeded(den)` | `number` of decimal places for a terminating denominator. |
| `fractionToDecimalText(num, den, digits, rounding?)` | `{ text: string, exact: boolean }` with 0 to 100 decimal places. |
| `writeFeetInches(totalInches, denominator)` | Feet and inches text such as `5' 3 7/16"`. |

### `writeRoman`

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Call:** `writeRoman(value: number): string`

**Inputs:** `value` (`number`, no unit, integer from 1 to 3999).

**Result:** `string`, upper-case standard Roman numeral.

**Errors:** `NumconvError` (`kind: "invalid"`, `argument: "value"`) if `value` is outside 1 to 3999.

### `parseRoman`

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Call:** `parseRoman(value: string): number`

**Inputs:** `value` (`string`, no unit, standard upper-case Roman numeral from `I` to `MMMCMXCIX`).

**Result:** `number`, integer from 1 to 3999.

**Errors:** `NumconvError` (`kind: "invalid"`, `argument: "text"`) if `value` is not standard.

### `writeCardinal`

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Call:** `writeCardinal(value: bigint | number): string`

**Inputs:** `value` (`bigint | number`, no unit, signed 128-bit integer).

**Result:** `string`, English short-scale cardinal words.

**Errors:** `NumconvError` if `value` is not a valid signed 128-bit integer.

### `writeOrdinal`

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Call:** `writeOrdinal(value: bigint | number): string`

**Inputs:** `value` (`bigint | number`, no unit, unsigned 128-bit integer).

**Result:** `string`, English short-scale ordinal words.

**Errors:** `NumconvError` if `value` is outside unsigned 128-bit range.

### `writeOrdinalNumber`

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Call:** `writeOrdinalNumber(value: bigint | number): string`

**Inputs:** `value` (`bigint | number`, no unit, unsigned 128-bit integer).

**Result:** `string`, decimal digits with `st`, `nd`, `rd`, or `th`.

**Errors:** `NumconvError` if `value` is outside unsigned 128-bit range.

### `parseCardinal`

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Call:** `parseCardinal(value: string): bigint`

**Inputs:** `value` (`string`, no unit, exact form from `writeCardinal`).

**Result:** `bigint`, signed 128-bit value.

**Errors:** `NumconvError` (`kind: "invalid"` for bad text, `kind: "overflow"` if outside signed 128-bit range).

### `writeRadix`

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Call:** `writeRadix(value: bigint | number, base: number): string`

**Inputs:** `value` (`bigint | number`, no unit, signed 128-bit), `base` (`number`, no unit, 2 to 36).

**Result:** `string`, lower-case digits with optional `-`.

**Errors:** `NumconvError` (`kind: "invalid"`) if `base` is outside 2 to 36 or `value` is out of range.

### `parseRadix`

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Call:** `parseRadix(value: string, base: number): bigint`

**Inputs:** `value` (`string`, no unit, digits with optional leading `-`), `base` (`number`, no unit, 2 to 36).

**Result:** `bigint`, signed 128-bit value.

**Errors:** `NumconvError` (`kind: "invalid"` or `"overflow"`).

### `writeNegativeRadix`

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Call:** `writeNegativeRadix(value: bigint | number, base: number): string`

**Inputs:** `value` (`bigint | number`, no unit, signed 128-bit), `base` (`number`, no unit, magnitude 2 to 36 for base `-base`).

**Result:** `string`, signless lower-case digits.

**Errors:** `NumconvError` (`kind: "invalid"`) if `base` is outside 2 to 36 or `value` is out of range.

### `parseNegativeRadix`

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Call:** `parseNegativeRadix(value: string, base: number): bigint`

**Inputs:** `value` (`string`, no unit, signless digits), `base` (`number`, no unit, magnitude 2 to 36 for base `-base`).

**Result:** `bigint`, signed 128-bit value.

**Errors:** `NumconvError` (`kind: "invalid"` or `"overflow"`).

### `writeBalancedTernary`

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Call:** `writeBalancedTernary(value: bigint | number): string`

**Inputs:** `value` (`bigint | number`, no unit, signed 128-bit).

**Result:** `string`, digits `-`, `0`, and `+`.

**Errors:** `NumconvError` if `value` is outside signed 128-bit range.

### `parseBalancedTernary`

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Call:** `parseBalancedTernary(value: string): bigint`

**Inputs:** `value` (`string`, no unit, non-empty string of `-`, `0`, `+`).

**Result:** `bigint`, signed 128-bit value.

**Errors:** `NumconvError` (`kind: "invalid"` or `"overflow"`).

### `decimalTextToFraction`

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Call:** `decimalTextToFraction(value: string): Fraction`

**Inputs:** `value` (`string`, no unit, decimal text with optional sign, point, and exponent).

**Result:** `Fraction` (`{ num: bigint, den: bigint }`) in lowest terms.

**Errors:** `NumconvError` (`kind: "invalid"` for bad text, `kind: "overflow"` if the reduced value does not fit).

### `floatToFractionExact`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Call:** `floatToFractionExact(x: number): Fraction`

**Inputs:** `x` (`number`, no unit, finite IEEE 754 double).

**Result:** `Fraction` in lowest terms.

**Errors:** `NumconvError` (`kind: "invalid"` for NaN or infinity, `kind: "overflow"` if the exact value does not fit).

### `bestFraction`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Call:** `bestFraction(x: number, maxDenominator: bigint | number): Fraction`

**Inputs:** `x` (`number`, no unit, finite), `maxDenominator` (`bigint | number`, no unit, `1` to `2^64 - 1`).

**Result:** `Fraction` in lowest terms. Ties go to the smaller denominator.

**Errors:** `NumconvError` (`kind: "invalid"` or `"overflow"`).

### `bestFractionExact`

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Call:** `bestFractionExact(num: bigint | number, den: bigint | number, maxDenominator: bigint | number): Fraction`

**Inputs:** `num` (`bigint | number`, no unit, signed 128-bit), `den` (`bigint | number`, no unit, unsigned 128-bit, at least 1), `maxDenominator` (`bigint | number`, no unit, `1` to `2^64 - 1`).

**Result:** `Fraction` in lowest terms.

**Errors:** `NumconvError` (`kind: "invalid"` if `den` is 0 or `maxDenominator` is out of range, `kind: "overflow"` if a result does not fit).

### `bestFractionText`

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Call:** `bestFractionText(value: string, maxDenominator: bigint | number): Fraction`

**Inputs:** `value` (`string`, no unit, decimal text), `maxDenominator` (`bigint | number`, no unit, `1` to `2^64 - 1`).

**Result:** `Fraction` in lowest terms.

**Errors:** `NumconvError` (`kind: "invalid"` or `"overflow"`).

### `nearestFractionOf`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Call:** `nearestFractionOf(x: number, denominator: bigint | number): MixedFraction`

**Inputs:** `x` (`number`, no unit, finite), `denominator` (`bigint | number`, no unit, `1` to `2^64 - 1`).

**Result:** `MixedFraction` (`{ whole: bigint, num: bigint, den: bigint }`). `num` has the sign of `x`.

**Errors:** `NumconvError` (`kind: "invalid"` or `"overflow"`).

### `nearestFractionError`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Call:** `nearestFractionError(x: number, denominator: bigint | number): number`

**Inputs:** `x` (`number`, no unit, finite), `denominator` (`bigint | number`, no unit, `1` to `2^64 - 1`).

**Result:** `number`, signed rounding error in the unit of `x`.

**Errors:** Same as `nearestFractionOf`.

### `writeMixed`

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Call:** `writeMixed(num: bigint | number, den: bigint | number): string`

**Inputs:** `num` (`bigint | number`, no unit, signed 128-bit), `den` (`bigint | number`, no unit, unsigned 128-bit, at least 1).

**Result:** `string`, reduced mixed number text.

**Errors:** `NumconvError` (`kind: "invalid"`) if `den` is 0 or an argument is out of range.

### `writeFraction`

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Call:** `writeFraction(num: bigint | number, den: bigint | number): string`

**Inputs:** `num` (`bigint | number`, no unit, signed 128-bit), `den` (`bigint | number`, no unit, unsigned 128-bit, at least 1).

**Result:** `string`, reduced fraction text (`"3/1"` for whole numbers).

**Errors:** `NumconvError` (`kind: "invalid"`) if `den` is 0 or an argument is out of range.

### `parseFraction`

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Call:** `parseFraction(value: string): Fraction`

**Inputs:** `value` (`string`, no unit, fraction, mixed number, integer, or Unicode vulgar fraction).

**Result:** `Fraction` in lowest terms.

**Errors:** `NumconvError` (`kind: "invalid"` or `"overflow"`).

### `isTerminatingDecimal`

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Call:** `isTerminatingDecimal(den: bigint | number): boolean`

**Inputs:** `den` (`bigint | number`, no unit, unsigned 128-bit, reduced denominator).

**Result:** `boolean` (`false` for 0).

**Errors:** `NumconvError` if `den` is outside unsigned 128-bit range.

### `decimalDigitsNeeded`

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Call:** `decimalDigitsNeeded(den: bigint | number): number`

**Inputs:** `den` (`bigint | number`, no unit, unsigned 128-bit, reduced denominator).

**Result:** `number`, required decimal places.

**Errors:** `NumconvError` (`kind: "invalid"`, `argument: "den"`) if `den` is 0 or has a prime factor other than 2 and 5.

### `fractionToDecimalText`

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Call:** `fractionToDecimalText(num: bigint | number, den: bigint | number, digits: number, rounding?: "half-even" | "half-up" | "toward-zero"): { text: string; exact: boolean }`

**Inputs:** `num` (`bigint | number`, no unit, signed 128-bit), `den` (`bigint | number`, no unit, unsigned 128-bit, at least 1), `digits` (`number`, no unit, 0 to 100), `rounding` (`"half-even"`, `"half-up"`, or `"toward-zero"`, default `"half-even"`).

**Result:** `{ text: string, exact: boolean }`.

**Errors:** `NumconvError` (`kind: "invalid"` for bad `den`, `digits`, or `rounding`; `kind: "overflow"` on 128-bit overflow).

### `writeFeetInches`

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Call:** `writeFeetInches(totalInches: number, denominator: bigint | number): string`

**Inputs:** `totalInches` (`number`, unit: inches, finite), `denominator` (`bigint | number`, no unit, `1` to `2^64 - 1`).

**Result:** `string`, feet and inches text.

**Errors:** Same as `nearestFractionOf`.

## Licence

MIT OR Apache-2.0.

## Release notes

There is no release yet. Each change is in the [change log](https://github.com/ricemath/ricemath-numconv/blob/main/CHANGELOG.md).

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
