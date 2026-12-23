# numconv for Java

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, and digits in many bases.
All values and bases have no units.

Languages: [Rust](../docs/pages/functions.md) | [C](../docs/c-api.md) | [Python](../python/README.md) | [R](../r/README.md) | Java

## Install

The package is `com.ricemath.numconv`. It needs Java 22 or later.
It calls the C library with the Foreign Function and Memory API. It has no JNI code and no other package.
Build the C library, then compile the sources. Rust and Cargo are required for the first step.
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
If no library loads, the error names the property and the expected file name.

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
The C library has no callback and no `f32` form, so no function is left out.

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

## Release notes

Nothing is published yet. This is the first Java release: all 12 functions of the C library.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/java)

Copyright (c) 2026 Kevin J. Rice. MIT or Apache-2.0.

<!-- user-page -->
