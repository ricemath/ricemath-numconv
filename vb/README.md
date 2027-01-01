# numconv for Visual Basic

**Languages:** [Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

This page is for VB.NET on .NET 10 or newer. It turns whole numbers into text and text back into whole numbers.
It writes Roman numerals, English names, digits in many bases and fractions.
Visual Basic calls the C# assembly `RiceMath.Numconv`, which calls the C library. There is no second wrapper.
VBA in Office is not covered. For Excel, see the [Excel page](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md).

## Install

Build it from the source. Rust, Cargo and the .NET SDK are required. Run these commands at the root of the checkout:

```sh
cargo build --release -p ricemath-numconv-capi
export RICEMATH_NUMCONV_LIB="$PWD/target/release/libricemath_numconv_capi.so"
```

Add a project reference to `csharp/src/RiceMath.Numconv.csproj` in your `.vbproj` file:

```xml
<ItemGroup>
  <ProjectReference Include="path/to/csharp/src/RiceMath.Numconv.csproj" />
</ItemGroup>
```

Set `RICEMATH_NUMCONV_LIB` to the built C library. Use the file name of your platform:
`libricemath_numconv_capi.so` on Linux, `libricemath_numconv_capi.dylib` on macOS and `ricemath_numconv_capi.dll` on Windows.

## Example

```vb
Imports RiceMath.Numconv

Module Example
    Sub Main()
        Console.WriteLine(Numconv.WriteRoman(1994))
        Console.WriteLine(Numconv.WriteCardinal(-121))
        Console.WriteLine(Numconv.ParseRadix("-FF", 16))
    End Sub
End Module
```

Output:

```text
MCMXCIV
minus one hundred twenty-one
-255
```

## Errors

Catch `NumconvException`. Read `Kind` for the error kind: `Invalid`, `Length`, `Overflow`, `Null` or `Internal`.
Read `Argument` for the name of the input and `Reason` for the cause.
A number that does not fit the C type gives `Overflow` and names `value`.

```vb
Try
    Numconv.ParseRadix("2", 2)
Catch e As NumconvException
    Console.WriteLine(e.Kind.ToString() & " " & e.Argument & " " & e.Reason)
End Try
```

Output:

```text
Invalid text must contain digits permitted by the base and sign rule
```

## Results with a standard deviation

This library has no call that gives a measured number with a standard deviation.

## Functions

Values of 128 bits use `Int128` and `UInt128`. A fraction is the structure `Fraction` with `Numerator` and `Denominator`, in lowest terms.
The table is the same as in the [C# and .NET page](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md). Each name is a shared method of the class `Numconv`.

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

### write_roman

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

In Visual Basic: `Numconv.WriteRoman`.

### parse_roman

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

In Visual Basic: `Numconv.ParseRoman`.

### write_cardinal

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

In Visual Basic: `Numconv.WriteCardinal`.

### write_ordinal

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

In Visual Basic: `Numconv.WriteOrdinal`.

### write_ordinal_number

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

In Visual Basic: `Numconv.WriteOrdinalNumber`.

### parse_cardinal

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

In Visual Basic: `Numconv.ParseCardinal`.

### write_radix

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

In Visual Basic: `Numconv.WriteRadix`.

### parse_radix

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

In Visual Basic: `Numconv.ParseRadix`.

### write_negative_radix

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

In Visual Basic: `Numconv.WriteNegativeRadix`.

### parse_negative_radix

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

In Visual Basic: `Numconv.ParseNegativeRadix`.

### write_balanced_ternary

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

In Visual Basic: `Numconv.WriteBalancedTernary`.

### parse_balanced_ternary

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

In Visual Basic: `Numconv.ParseBalancedTernary`.

### decimal_text_to_fraction

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

In Visual Basic: `Numconv.DecimalTextToFraction`.

### float_to_fraction_exact

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

In Visual Basic: `Numconv.FloatToFractionExact`.

### best_fraction

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

In Visual Basic: `Numconv.BestFraction`.

### best_fraction_exact

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

In Visual Basic: `Numconv.BestFractionExact`.

### best_fraction_text

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

In Visual Basic: `Numconv.BestFractionText`.

### nearest_fraction_of

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

In Visual Basic: `Numconv.NearestFractionOf`.

### nearest_fraction_error

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

In Visual Basic: `Numconv.NearestFractionError`.

### write_mixed

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

In Visual Basic: `Numconv.WriteMixed`.

### write_fraction

**In plain words:** Writes a fraction in lowest terms as `37/16`.

In Visual Basic: `Numconv.WriteFraction`.

### parse_fraction

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

In Visual Basic: `Numconv.ParseFraction`.

### is_terminating_decimal

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

In Visual Basic: `Numconv.IsTerminatingDecimal`.

### decimal_digits_needed

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

In Visual Basic: `Numconv.DecimalDigitsNeeded`.

### fraction_to_decimal_text

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

In Visual Basic: `Numconv.FractionToDecimalText`.

### write_feet_inches

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

In Visual Basic: `Numconv.WriteFeetInches`.

## Release notes

No release yet.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
