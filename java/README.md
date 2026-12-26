# numconv for Java

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, and digits in many bases.
All values and bases have no units.


## Install

The package is `com.ricemath.numconv`. It needs Java 22 or later.
It calls the C library with the Foreign Function and Memory API. It has no JNI code and no other package.
The package is not on Maven Central yet.

Until then, build it from the source. Rust and Cargo are required for the first step.
Run these commands at the root of the checkout. The build uses no network.

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
mkdir -p target/java/main
javac --release 22 -d target/java/main java/src/main/java/com/ricemath/numconv/*.java
jar --create --file target/java/ricemath-numconv.jar -C target/java/main .
java --enable-native-access=ALL-UNNAMED -Dricemath.numconv.lib="$PWD/target/release/libricemath_numconv_capi.so" -cp target/java/ricemath-numconv.jar:<your classes> <your main class>
```

Use the name of the C library for your platform in `ricemath.numconv.lib`.
You can set the environment variable `RICEMATH_NUMCONV_LIB` instead.

## Later: Maven Central

The jar contains the C library. No C installation is required.
When the package is on Maven Central, this command installs it:

Maven:

```xml
<dependency>
  <groupId>com.ricemath</groupId>
  <artifactId>ricemath-numconv</artifactId>
  <version>0.1.0</version>
</dependency>
```

Gradle:

```groovy
implementation 'com.ricemath:ricemath-numconv:0.1.0'
```

The jar supports Linux x86_64 and aarch64, macOS x86_64 and aarch64,
and Windows x86_64 and aarch64.
The resource path is `native/<os>-<arch>/<file>`.
The loader copies the library to a private temporary folder.
It unloads the library and removes that folder when the process exits normally.

The library file is found in this order:

1. The file named by the system property `ricemath.numconv.lib`.
2. The file named by the environment variable `RICEMATH_NUMCONV_LIB`.
3. A library packed in the jar.
4. The system library path.

Start Java with `--enable-native-access=ALL-UNNAMED`.
If no library loads, the error names the platform, the property, and the expected file name.

## Example

```java
import com.ricemath.numconv.Numconv;

public class Example {
    public static void main(String[] args) {
        System.out.println(Numconv.writeRoman(1994));
        System.out.println(Numconv.writeCardinal(-121));
        System.out.println(Numconv.parseRadix("-FF", 16));
    }
}
```

Run it:

```sh
java --enable-native-access=ALL-UNNAMED -Dricemath.numconv.lib=target/release/libricemath_numconv_capi.so -cp target/java/main Example.java
```

Output:

```text
MCMXCIV
minus one hundred twenty-one
-255
```

## Errors

Catch `NumconvException`. It is an unchecked exception.
Read `kind()` for the error kind: `INVALID`, `LENGTH`, `OVERFLOW`, `NULL` or `INTERNAL`.
Read `argument()` and `reason()` for the detail, and `expected()` and `found()` for sizes.
A number that does not fit the C type gives `OVERFLOW` and names `value`.
No status code of the C library reaches the caller.

```java
try {
    Numconv.parseRadix("2", 2);
} catch (NumconvException e) {
    System.out.println(e.kind() + " " + e.argument() + " " + e.reason());
}
```

Output:

```text
INVALID text must contain digits permitted by the base and sign rule
```

## Functions

Values of 128 bits use `BigInteger`. A writer also has a `long` form.
Each method uses its own memory and keeps none after the call.
Calls can run from many threads.
The C library has no callback and no `f32` form.

## Fractions

A fraction is the record `Numconv.Fraction(BigInteger numerator, BigInteger denominator)` in lowest terms. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1. A larger value throws `NumconvException` with kind `OVERFLOW`. A `long` that is a denominator limit must be 0 or more. There is no `float` form, because Rust has none. The plain call comes first:

```java
Numconv.Fraction f = Numconv.bestFraction(3.141592653589793, 10); // 22/7
```

| Method | Result and rule |
|---|---|
| `writeRoman(int value)` | `String`. Standard Roman numeral, 1 to 3999. |
| `parseRoman(String text)` | `int`. Reads a strict standard Roman numeral. |
| `writeCardinal(BigInteger value)` | `String`. English name of a signed 128-bit integer. |
| `parseCardinal(String text)` | `BigInteger`. Reads the exact English form from the writer. |
| `writeOrdinal(BigInteger value)` | `String`. English ordinal name of an unsigned 128-bit integer. |
| `writeOrdinalNumber(BigInteger value)` | `String`. Ordinal digits, such as `21st`. |
| `writeRadix(BigInteger value, int base)` | `String`. Signed 128-bit integer in base 2 to 36. |
| `parseRadix(String text, int base)` | `BigInteger`. Reads digits in base 2 to 36. |
| `writeNegativeRadix(BigInteger value, int base)` | `String`. Digits in base -base. The size is 2 to 36. |
| `parseNegativeRadix(String text, int base)` | `BigInteger`. Reads digits in base -base. |
| `writeBalancedTernary(BigInteger value)` | `String`. Digits `-`, `0` and `+`. |
| `parseBalancedTernary(String text)` | `BigInteger`. Reads balanced ternary. |
| `decimalTextToFraction(String text)` | `Fraction`. Exact value of a decimal text such as `1.50`. |
| `floatToFractionExact(double x)` | `Fraction`. Exact value of a double. |
| `bestFraction(double x, long maxDenominator)` | `Fraction`. Nearest fraction with a denominator of at most `maxDenominator`. |
| `bestFractionExact(BigInteger numerator, BigInteger denominator, long maxDenominator)` | `Fraction`. The same for an exact fraction. |
| `bestFractionText(String text, long maxDenominator)` | `Fraction`. The same for a decimal text. |
| `nearestFractionOf(double x, long denominator)` | `Parts(whole, numerator, denominator)`. Not reduced. |
| `nearestFractionError(double x, long denominator)` | `double`. Signed error of that fraction. |
| `writeMixed(BigInteger numerator, BigInteger denominator)` | `String`. Mixed number such as `133 15/26`. |
| `writeFraction(BigInteger numerator, BigInteger denominator)` | `String`. Fraction such as `37/16`. |
| `parseFraction(String text)` | `Fraction`. Reads `37/16` or `2 5/16`. |
| `isTerminatingDecimal(BigInteger denominator)` | `boolean`. True when the decimal form is finite. |
| `decimalDigitsNeeded(BigInteger denominator)` | `long`. Digits of a finite decimal form. |
| `fractionToDecimalText(BigInteger numerator, BigInteger denominator, int digits, Rounding rounding)` | `DecimalText(text, exact)`. `Rounding` is `HALF_EVEN`, `HALF_UP` or `TOWARD_ZERO`. |
| `writeFeetInches(double totalInches, long denominator)` | `String`. Text such as `5' 3 7/16"`. |

English only. No currency or fractions.

## Release workflow

A manual workflow run builds and tests. Only a `v*` tag can publish.
The tag must match the POM version. The `maven-central` environment supplies
`CENTRAL_USERNAME`, `CENTRAL_PASSWORD`, `MAVEN_GPG_PRIVATE_KEY`, and
`MAVEN_GPG_PASSPHRASE`. Use a Central Portal user token for the first two values.
The signing key must have its public key on a public key server.
A missing secret stops publication with a clear error.
A version already on Maven Central is skipped.
The same jar is replayed on all six platforms before publication.

## Release notes

Nothing is published yet. This is the first Java release: all 12 functions of the C library.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/java)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
