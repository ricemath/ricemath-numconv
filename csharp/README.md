# numconv for C# and .NET

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, and digits in many bases.
All values and bases have no units.


## Install

Build it from the source. Rust, Cargo and the .NET SDK are required.
Run these commands at the root of the checkout:

```sh
cargo build --release -p ricemath-numconv-capi
dotnet build csharp/src/RiceMath.Numconv.csproj
dotnet add <your-project>.csproj reference csharp/src/RiceMath.Numconv.csproj
export RICEMATH_NUMCONV_LIB="$PWD/target/release/libricemath_numconv_capi.so"
```

Use the name of the C library for your platform in `RICEMATH_NUMCONV_LIB` (see the file names below).

When the package is on NuGet, this command installs it:

```text
dotnet add package RiceMath.Numconv
```

The package is `RiceMath.Numconv`. It targets `net10.0`. It depends on no other package.
It holds the C library `ricemath_numconv_capi` for each platform in `runtimes/<rid>/native/`.
You install no C library.

Platforms in the package: `linux-x64`, `linux-arm64`, `osx-x64`, `osx-arm64` and `win-x64`.
The platform `win-arm64` is not built, so the package has no library for it.
On `win-arm64` set `RICEMATH_NUMCONV_LIB` to a library that you built.

The library file is found in this order:

1. The file named by the environment variable `RICEMATH_NUMCONV_LIB`.
2. The file next to the application (the library of the package).
3. The system library path.

If no library loads, the error names `RICEMATH_NUMCONV_LIB` and the expected file name.
The name is `libricemath_numconv_capi.so` on Linux, `libricemath_numconv_capi.dylib` on macOS and
`ricemath_numconv_capi.dll` on Windows.

## Example

```csharp
using RiceMath.Numconv;

Console.WriteLine(Numconv.WriteRoman(1994));
Console.WriteLine(Numconv.WriteCardinal(-121));
Console.WriteLine(Numconv.ParseRadix("-FF", 16));
```

Output:

```text
MCMXCIV
minus one hundred twenty-one
-255
```

F#:

```fsharp
open RiceMath.Numconv

printfn "%s" (Numconv.WriteRoman 1994)
printfn "%s" (Numconv.WriteRadix(255, 16))
```

Output:

```text
MCMXCIV
FF
```

Visual Basic:

```vb
Imports RiceMath.Numconv

Module Example
    Sub Main()
        Console.WriteLine(Numconv.WriteRoman(1994))
        Console.WriteLine(Numconv.WriteRadix(255, 16))
    End Sub
End Module
```

Output:

```text
MCMXCIV
FF
```

## Errors

Catch `NumconvException`. Read `Kind` for the error kind: `Invalid`, `Length`, `Overflow`,
`Null` or `Internal`. Read `Argument` and `Reason` for the detail, and `Expected` and `Found` for sizes.
A number that does not fit the C type gives `Overflow` and names `value`.
No status code of the C library reaches the caller. The process does not stop.

```csharp
try
{
    Numconv.ParseRadix("2", 2);
}
catch (NumconvException e)
{
    Console.WriteLine(e.Kind + " " + e.Argument + " " + e.Reason);
}
```

Output:

```text
Invalid text must contain digits permitted by the base and sign rule
```

## Functions

Values of 128 bits use `Int128` and `UInt128`. Each method uses its own memory and keeps none after the call.
Calls can run from many threads.
The C library has no callback and no `f32` form.

## Fractions

A fraction is the record `Fraction(Int128 Numerator, UInt128 Denominator)` in lowest terms. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1. A larger value throws `NumconvException` with kind `Overflow`. There is no `float` form, because Rust has none. The plain call comes first:

```csharp
Fraction f = Numconv.BestFraction(3.141592653589793, 10); // 22/7
```

| Method | Result and rule |
|---|---|
| `WriteRoman(int value)` | `string`. Standard Roman numeral, 1 to 3999. |
| `ParseRoman(string text)` | `int`. Reads a strict standard Roman numeral. |
| `WriteCardinal(Int128 value)` | `string`. English name of a signed 128-bit integer. |
| `ParseCardinal(string text)` | `Int128`. Reads the exact English form from the writer. |
| `WriteOrdinal(UInt128 value)` | `string`. English ordinal name of an unsigned 128-bit integer. |
| `WriteOrdinalNumber(UInt128 value)` | `string`. Ordinal digits, such as `21st`. |
| `WriteRadix(Int128 value, int radix)` | `string`. Signed 128-bit integer in base 2 to 36. |
| `ParseRadix(string text, int radix)` | `Int128`. Reads digits in base 2 to 36. |
| `WriteNegativeRadix(Int128 value, int radix)` | `string`. Digits in base -radix. The size is 2 to 36. |
| `ParseNegativeRadix(string text, int radix)` | `Int128`. Reads digits in base -radix. |
| `WriteBalancedTernary(Int128 value)` | `string`. Digits `-`, `0` and `+`. |
| `ParseBalancedTernary(string text)` | `Int128`. Reads balanced ternary. |
| `DecimalTextToFraction(string text)` | `Fraction`. Exact value of a decimal text such as `1.50`. |
| `FloatToFractionExact(double x)` | `Fraction`. Exact value of a double. |
| `BestFraction(double x, ulong maxDenominator)` | `Fraction`. Nearest fraction with a denominator of at most `maxDenominator`. |
| `BestFractionExact(Int128 numerator, UInt128 denominator, ulong maxDenominator)` | `Fraction`. The same for an exact fraction. |
| `BestFractionText(string text, ulong maxDenominator)` | `Fraction`. The same for a decimal text. |
| `NearestFractionOf(double x, ulong denominator)` | `(Int128 Whole, Int128 Numerator, UInt128 Denominator)`. Not reduced. |
| `NearestFractionError(double x, ulong denominator)` | `double`. Signed error of that fraction. |
| `WriteMixed(Int128 numerator, UInt128 denominator)` | `string`. Mixed number such as `133 15/26`. |
| `WriteFraction(Int128 numerator, UInt128 denominator)` | `string`. Fraction such as `37/16`. |
| `ParseFraction(string text)` | `Fraction`. Reads `37/16` or `2 5/16`. |
| `IsTerminatingDecimal(UInt128 denominator)` | `bool`. True when the decimal form is finite. |
| `DecimalDigitsNeeded(UInt128 denominator)` | `uint`. Digits of a finite decimal form. |
| `FractionToDecimalText(Int128 numerator, UInt128 denominator, uint digits, Rounding rounding)` | `(string Text, bool Exact)`. `Rounding` is `HalfEven`, `HalfUp` or `TowardZero`. |
| `WriteFeetInches(double totalInches, ulong denominator)` | `string`. Text such as `5' 3 7/16"`. |

English only. No currency or fractions.

## Release notes

Version 0.1: first release of the C# binding.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/csharp)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
