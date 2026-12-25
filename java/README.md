# numconv for Java

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, and digits in many bases.
All values and bases have no units.

Languages: [Rust](../docs/pages/functions.md) | [C](../docs/c-api.md) | [Python](../python/README.md) | [R](../r/README.md) | [Java](../java/README.md) | [C# and .NET](../csharp/README.md)

## Install

The package is `com.ricemath.numconv`. It needs Java 22 or later.
It calls the C library with the Foreign Function and Memory API. It has no JNI code and no other package.
Add one dependency. The jar contains the C library. No C installation is required.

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

To build from source, build the C library, then compile the sources. Rust and Cargo are required for the first step.
Run these commands at the root of the checkout. The build uses no network.

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
mkdir -p target/java/main
javac --release 22 -d target/java/main java/src/main/java/com/ricemath/numconv/*.java
```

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

## Fractions: not offered yet

The C library has 14 fraction functions. The Java methods are not written yet: a later task adds them, with `BigInteger` for the numerator and the denominator. Until then these names have no Java method: `decimalTextToFraction(`, `floatToFractionExact(`, `bestFraction(`, `bestFractionExact(`, `bestFractionText(`, `nearestFractionOf(`, `nearestFractionError(`, `writeMixed(`, `writeFraction(`, `parseFraction(`, `isTerminatingDecimal(`, `decimalDigitsNeeded(`, `fractionToDecimalText(`, `writeFeetInches(`.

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

Copyright (c) 2026 Kevin J. Rice. MIT or Apache-2.0.

<!-- user-page -->
