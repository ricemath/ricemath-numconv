# numconv for Kotlin

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, digits in many bases, and fractions.
All values and bases have no units. The library has no call with a standard deviation, and no `bulk` or `batch` call.

The package is a thin Kotlin layer over the Java package. It makes no calculation. It uses named and default arguments and results with field names.
It is for the desktop and server JVM, Java 22 or later. It is not for Android.

## Install

The package is `com.ricemath.numconv.kotlin`. It needs Java 22 or later, `kotlinc`, and the Java package.
The package is not on Maven Central yet. Build it from the source folder.
Rust and Cargo are required for the first step. Run these commands at the root of the checkout. The build uses no network.

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
mkdir -p target/kotlin/java target/kotlin/main
javac --release 22 -d target/kotlin/java java/src/main/java/com/ricemath/numconv/*.java
kotlinc -jvm-target 22 -cp target/kotlin/java -d target/kotlin/main kotlin/src/main/kotlin/com/ricemath/numconv/kotlin/*.kt
```

Start your program with `--enable-native-access=ALL-UNNAMED`.
Name the C library in the system property `ricemath.numconv.lib`, or in the environment variable `RICEMATH_NUMCONV_LIB`.
The class path holds `target/kotlin/main`, `target/kotlin/java` and `kotlin-stdlib.jar`.

## Example

```kotlin
import com.ricemath.numconv.kotlin.Numconv

fun main() {
    println(Numconv.writeRoman(1994))
    println(Numconv.writeCardinal(-121L))
    println(Numconv.parseRadix("-FF", base = 16))
    println(Numconv.bestFraction(3.141592653589793, maxDenominator = 10))
}
```

Build and run it from the root of the checkout:

```sh
kotlinc -jvm-target 22 -cp target/kotlin/java:target/kotlin/main -d target/kotlin/example Example.kt
java --enable-native-access=ALL-UNNAMED -Dricemath.numconv.lib="$PWD/target/release/libricemath_numconv_capi.so" -cp target/kotlin/example:target/kotlin/main:target/kotlin/java:<path of kotlin-stdlib.jar> ExampleKt
```

Output:

```text
MCMXCIV
minus one hundred twenty-one
-255
Fraction(numerator=22, denominator=7)
```

## Errors

A failed call throws `com.ricemath.numconv.NumconvException`. It is an unchecked exception.
Read `kind()` for the error kind: `INVALID`, `LENGTH`, `OVERFLOW`, `NULL` or `INTERNAL`.
Read `argument()` and `reason()` for the detail, and `expected()` and `found()` for sizes.
A number that does not fit the C type gives `OVERFLOW` and names `value`.

```kotlin
try {
    Numconv.parseRadix("2", base = 2)
} catch (e: NumconvException) {
    println("${e.kind()} ${e.argument()} ${e.reason()}")
}
```

Output:

```text
INVALID text must contain digits permitted by the base and sign rule
```

## Results

A fraction is `Fraction(numerator, denominator)` in lowest terms. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.
`nearestFractionOf` gives `Parts(whole, numerator, denominator)`, not reduced.
`fractionToDecimalText` gives `DecimalText(text, exact)`. `exact` is true when no digit was lost.
The library gives no result with a standard deviation and a note.

## Functions

Values of 128 bits use `BigInteger`. A writer also has a `Long` form.
A denominator limit is a `Long` of 0 or more. A larger value is not possible: the call throws `OVERFLOW`.
There is no `Float` form, because the C library has none. There is no `bulk` or `batch` call.
Each call uses its own memory and keeps none after the call. Calls can run from many threads.

| Function | Result and rule |
|---|---|
| `writeRoman(value: Int)` | `String`. Standard Roman numeral, 1 to 3999. |
| `parseRoman(text: String)` | `Int`. Reads a strict standard Roman numeral. |
| `writeCardinal(value: BigInteger)` | `String`. English name of a signed 128-bit integer. |
| `parseCardinal(text: String)` | `BigInteger`. Reads the exact English form from the writer. |
| `writeOrdinal(value: BigInteger)` | `String`. English ordinal name of an unsigned 128-bit integer. |
| `writeOrdinalNumber(value: BigInteger)` | `String`. Ordinal digits, such as `21st`. |
| `writeRadix(value: BigInteger, base: Int = 10)` | `String`. Signed 128-bit integer in base 2 to 36. |
| `parseRadix(text: String, base: Int = 10)` | `BigInteger`. Reads digits in base 2 to 36. |
| `writeNegativeRadix(value: BigInteger, base: Int)` | `String`. Digits in base -base. The size is 2 to 36. |
| `parseNegativeRadix(text: String, base: Int)` | `BigInteger`. Reads digits in base -base. |
| `writeBalancedTernary(value: BigInteger)` | `String`. Digits `-`, `0` and `+`. |
| `parseBalancedTernary(text: String)` | `BigInteger`. Reads balanced ternary. |
| `decimalTextToFraction(text: String)` | `Fraction`. Exact value of a decimal text such as `1.50`. |
| `floatToFractionExact(x: Double)` | `Fraction`. Exact value of a double. |
| `bestFraction(x: Double, maxDenominator: Long)` | `Fraction`. Nearest fraction with a denominator of at most `maxDenominator`. |
| `bestFractionExact(numerator: BigInteger, denominator: BigInteger, maxDenominator: Long)` | `Fraction`. The same for an exact fraction. |
| `bestFractionText(text: String, maxDenominator: Long)` | `Fraction`. The same for a decimal text. |
| `nearestFractionOf(x: Double, denominator: Long)` | `Parts`. Whole part and fraction. Not reduced. |
| `nearestFractionError(x: Double, denominator: Long)` | `Double`. Signed error of that fraction. |
| `writeMixed(numerator: BigInteger, denominator: BigInteger)` | `String`. Mixed number such as `133 15/26`. |
| `writeFraction(numerator: BigInteger, denominator: BigInteger)` | `String`. Fraction such as `37/16`. |
| `parseFraction(text: String)` | `Fraction`. Reads `37/16` or `2 5/16`. |
| `isTerminatingDecimal(denominator: BigInteger)` | `Boolean`. True when the decimal form is finite. |
| `decimalDigitsNeeded(denominator: BigInteger)` | `Long`. Digits of a finite decimal form. |
| `fractionToDecimalText(numerator: BigInteger, denominator: BigInteger, digits: Int, rounding: Rounding = HALF_EVEN)` | `DecimalText`. `Rounding` is `HALF_EVEN`, `HALF_UP` or `TOWARD_ZERO`. |
| `writeFeetInches(totalInches: Double, denominator: Long)` | `String`. Text such as `5' 3 7/16"`. |

English only. No currency.

## Release notes

Nothing is published yet. This is the first Kotlin release: all functions of the C library, through the Java package.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/kotlin)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
