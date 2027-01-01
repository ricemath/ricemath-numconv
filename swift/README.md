# numconv for Swift

**Languages:** [Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, digits in many bases, and fractions.
All values and bases have no units. A length is in inches. The library has no call with a standard deviation, and no `bulk` or `batch` call.

The package is for Swift 6 on Linux. It calls the C library of this project. The parts for iPhone and Mac are not in this release.

## Install

The package is a Swift package in the `swift/` folder. It needs Swift 6 and Rust with Cargo.
The package is not in a package index. Build the C library, then use a path dependency.
Run this command at the root of the checkout. The build uses no network.

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
```

In the `Package.swift` of your program, name the `swift/` folder as a path dependency:

```swift
dependencies: [
    .package(path: "../ricemath-numconv/swift"),
],
targets: [
    .executableTarget(
        name: "MyProgram",
        dependencies: [.product(name: "RiceMathNumconv", package: "swift")]
    ),
]
```

Build and run your program with the folder of the C library in the linker path and in the run path:

```sh
swift build -Xlinker -L../ricemath-numconv/target/release -Xlinker -rpath -Xlinker "$PWD/../ricemath-numconv/target/release"
```

## Example

```swift
import RiceMathNumconv

do {
    print(try Numconv.writeRoman(1994))
    print(try Numconv.writeCardinal(-121))
    print(try Numconv.parseRadix("-FF", base: 16))
    print(try Numconv.bestFraction(3.141592653589793, maxDenominator: 10))
} catch {
    print("error: \(error)")
}
```

Run it from the root of the checkout. The example program of the package has the same code:

```sh
swift run --package-path swift --scratch-path target/swift RiceMathNumconvExample -Xlinker -L$PWD/target/release -Xlinker -rpath -Xlinker $PWD/target/release
```

Output:

```text
MCMXCIV
minus one hundred twenty-one
-255
Fraction(numerator: 22, denominator: 7)
```

## Errors

A failed call throws `NumconvError`. Read `kind` for the error kind: `.invalid`, `.length`, `.overflow`, `.null` or `.internal`.
Read `argument` and `reason` for the detail, and `expected` and `found` for sizes.
A number that does not fit the C type gives `.overflow` and names `value`.

```swift
do {
    _ = try Numconv.parseRadix("2", base: 2)
} catch let error as NumconvError {
    print(error.kind, error.argument, error.reason)
}
```

Output:

```text
invalid text must contain digits permitted by the base and sign rule
```

## Results

A fraction is `Fraction(numerator, denominator)` in lowest terms. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.
`nearestFractionOf` gives `Parts(whole, numerator, denominator)`, not reduced.
`fractionToDecimalText` gives `DecimalText(text, exact)`. `exact` is true when no digit was lost.
The library gives no result with a standard deviation and a note.
Result types are `Sendable` structs. Calls can run from many threads.

## Functions

Values of 128 bits use `Int128` and `UInt128`. A denominator limit is a `UInt64`.
Each function that takes a `Double` has a `Float` form on the same line. The `Float` form widens the value to `Double`. The C library has no `Float` code.
There is no `bulk` or `batch` call. Each call uses its own memory and keeps none after the call.

| Function | Result and rule |
|---|---|
| `writeRoman(_ value: Int)` | `String`. Standard Roman numeral, 1 to 3999. |
| `parseRoman(_ text: String)` | `Int`. Reads a strict standard Roman numeral. |
| `writeCardinal(_ value: Int128)` | `String`. English name of a signed 128-bit integer. |
| `parseCardinal(_ text: String)` | `Int128`. Reads the exact English form from the writer. |
| `writeOrdinal(_ value: UInt128)` | `String`. English ordinal name of an unsigned 128-bit integer. |
| `writeOrdinalNumber(_ value: UInt128)` | `String`. Ordinal digits, such as `21st`. |
| `writeRadix(_ value: Int128, base: Int = 10)` | `String`. Signed 128-bit integer in base 2 to 36. |
| `parseRadix(_ text: String, base: Int = 10)` | `Int128`. Reads digits in base 2 to 36. |
| `writeNegativeRadix(_ value: Int128, base: Int)` | `String`. Digits in base -base. The base is 2 to 36. |
| `parseNegativeRadix(_ text: String, base: Int)` | `Int128`. Reads digits in base -base. |
| `writeBalancedTernary(_ value: Int128)` | `String`. Digits `-`, `0` and `+`. |
| `parseBalancedTernary(_ text: String)` | `Int128`. Reads balanced ternary. |
| `decimalTextToFraction(_ text: String)` | `Fraction`. Exact value of a decimal text such as `1.50`. |
| `floatToFractionExact(_ x: Double)` | `Fraction`. Exact value of a number. The `Float` form has the same line. |
| `bestFraction(_ x: Double, maxDenominator: UInt64)` | `Fraction`. Nearest fraction with a denominator of at most `maxDenominator`. The `Float` form has the same line. |
| `bestFractionExact(numerator: Int128, denominator: UInt128, maxDenominator: UInt64)` | `Fraction`. The same for an exact fraction. |
| `bestFractionText(_ text: String, maxDenominator: UInt64)` | `Fraction`. The same for a decimal text. |
| `nearestFractionOf(_ x: Double, denominator: UInt64)` | `Parts`. Whole part and fraction. Not reduced. The `Float` form has the same line. |
| `nearestFractionError(_ x: Double, denominator: UInt64)` | `Double`. Signed error of that fraction. The `Float` form has the same line. |
| `writeMixed(numerator: Int128, denominator: UInt128)` | `String`. Mixed number such as `133 15/26`. |
| `writeFraction(numerator: Int128, denominator: UInt128)` | `String`. Fraction such as `37/16`. |
| `parseFraction(_ text: String)` | `Fraction`. Reads `37/16` or `2 5/16`. |
| `isTerminatingDecimal(_ denominator: UInt128)` | `Bool`. True when the decimal form is finite. |
| `decimalDigitsNeeded(_ denominator: UInt128)` | `Int`. Digits of a finite decimal form. |
| `fractionToDecimalText(numerator: Int128, denominator: UInt128, digits: Int, rounding: Rounding = .halfEven)` | `DecimalText`. `Rounding` is `.halfEven`, `.halfUp` or `.towardZero`. |
| `writeFeetInches(_ totalInches: Double, denominator: UInt64)` | `String`. Length in inches as text such as `5' 3 7/16"`. The `Float` form has the same line. |

English only. No currency.

## Function details

Each function has its name, its words, and its row in the table above.

### writeRoman

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

### parseRoman

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

### writeCardinal

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

### writeOrdinal

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

### writeOrdinalNumber

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

### parseCardinal

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

### writeRadix

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

### parseRadix

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

### writeNegativeRadix

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

### parseNegativeRadix

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

### writeBalancedTernary

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

### parseBalancedTernary

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

### decimalTextToFraction

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

### floatToFractionExact

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

### bestFraction

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

### bestFractionExact

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

### bestFractionText

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

### nearestFractionOf

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

### nearestFractionError

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

### writeMixed

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

### writeFraction

**In plain words:** Writes a fraction in lowest terms as `37/16`.

### parseFraction

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

### isTerminatingDecimal

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

### decimalDigitsNeeded

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

### fractionToDecimalText

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

### writeFeetInches

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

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

Nothing is published yet. This is the first Swift release for Linux: all 26 plain functions of the C library.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/swift)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
