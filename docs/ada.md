# Ada library

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

This library turns whole numbers and fractions into text and text back into numbers. It writes Roman numerals, English number names, digits in many bases, and mixed numbers. The Ada crate `ricemath_numconv` is a native Ada 2022 port of every function of the Rust crate.

**What you can do with it:**

- Write a year as a Roman numeral, and read one back: [Write_Roman](#write_roman), [Parse_Roman](#parse_roman).
- Spell a number in English, for example for a cheque or a report: [Write_Cardinal](#write_cardinal).
- Spell a position in English ("twenty-first"): [Write_Ordinal](#write_ordinal).
- Write a position in short form ("21st"): [Write_Ordinal_Number](#write_ordinal_number).
- Read English number words back into a number: [Parse_Cardinal](#parse_cardinal).
- Convert a number to binary, octal, hexadecimal or any other base from 2 to 36, and back: [Write_Radix](#write_radix), [Parse_Radix](#parse_radix).
- Use unusual digit systems: base -2 and balanced ternary.
- Convert decimals and doubles to exact fractions, best fractions, mixed numbers, and feet and inches: `Ricemath_Numconv.Fraction`.

## Install

- Crate name: `ricemath_numconv`. Root package: `Ricemath_Numconv`.
- You need an Ada 2022 compiler (GNAT) and the Alire tool `alr`.
- The crate is not yet in the Alire index. When it is, add it to your crate with this command:

```text
alr with ricemath_numconv
```

- Until then, use it from a clone. Run this command in your crate, with the path of the clone:

```text
alr with ricemath_numconv --use=../ricemath-numconv/ada
```

## Quick start

This code reads English number words. It shows the success and the error path. `Say` prints one line. The full program is `ada/examples/numconv_example.adb`:

```ada
declare
   Words : constant Int_Result :=
     Parse.Parse_Cardinal ("minus one hundred twenty-one");
begin
   if Words.Ok then
      Say
        ("value = "
         & Ada.Strings.Fixed.Trim
             (Int128'Image (Words.Value), Ada.Strings.Left));
   else
      Say ("error: " & Error_Text (Words.Err));
   end if;
end;
```

The Roman numeral and base examples are in [Example](#example). `Parse_Roman` refuses `IIII` there.

Fraction example (prints `22/7`):

```ada
declare
   F      : constant Fraction.Fraction_Result :=
     Fraction.Best_Fraction (3.141592653589793, 10);
   Buf    : String (1 .. 32);
   Result : Text_Result;
begin
   if F.Ok then
      Fraction.Write_Fraction (F.Value.Num, F.Value.Den, Buf, Result);
      if Result.Ok then
         Put_Line (Buf (1 .. Result.Len));
      end if;
   end if;
end;
```

## Functions

| Rust function | Ada subprogram | Package |
| --- | --- | --- |
| `write_roman` | `Write_Roman` | `Ricemath_Numconv.Roman` |
| `parse_roman` | `Parse_Roman` | `Ricemath_Numconv.Roman` |
| `write_cardinal` | `Write_Cardinal` | `Ricemath_Numconv.Words` |
| `write_ordinal` | `Write_Ordinal` | `Ricemath_Numconv.Words` |
| `write_ordinal_number` | `Write_Ordinal_Number` | `Ricemath_Numconv.Words` |
| `parse_cardinal` | `Parse_Cardinal` | `Ricemath_Numconv.Parse` |
| `write_radix` | `Write_Radix` | `Ricemath_Numconv.Radix` |
| `parse_radix` | `Parse_Radix` | `Ricemath_Numconv.Radix` |
| `write_negative_radix` | `Write_Negative_Radix` | `Ricemath_Numconv.Radix` |
| `parse_negative_radix` | `Parse_Negative_Radix` | `Ricemath_Numconv.Radix` |
| `write_balanced_ternary` | `Write_Balanced_Ternary` | `Ricemath_Numconv.Radix` |
| `parse_balanced_ternary` | `Parse_Balanced_Ternary` | `Ricemath_Numconv.Radix` |
| `decimal_text_to_fraction` | `Decimal_Text_To_Fraction` | `Ricemath_Numconv.Fraction` |
| `float_to_fraction_exact` | `Float_To_Fraction_Exact` | `Ricemath_Numconv.Fraction` |
| `best_fraction` | `Best_Fraction` | `Ricemath_Numconv.Fraction` |
| `best_fraction_exact` | `Best_Fraction_Exact` | `Ricemath_Numconv.Fraction` |
| `best_fraction_text` | `Best_Fraction_Text` | `Ricemath_Numconv.Fraction` |
| `nearest_fraction_of` | `Nearest_Fraction_Of` | `Ricemath_Numconv.Fraction` |
| `nearest_fraction_error` | `Nearest_Fraction_Error` | `Ricemath_Numconv.Fraction` |
| `write_mixed` | `Write_Mixed` | `Ricemath_Numconv.Fraction` |
| `write_fraction` | `Write_Fraction` | `Ricemath_Numconv.Fraction` |
| `parse_fraction` | `Parse_Fraction` | `Ricemath_Numconv.Fraction` |
| `is_terminating_decimal` | `Is_Terminating_Decimal` | `Ricemath_Numconv.Fraction` |
| `decimal_digits_needed` | `Decimal_Digits_Needed` | `Ricemath_Numconv.Fraction` |
| `fraction_to_decimal_text` | `Fraction_To_Decimal_Text` | `Ricemath_Numconv.Fraction` |
| `write_feet_inches` | `Write_Feet_Inches` | `Ricemath_Numconv.Fraction` |

Rust `i128` and `u128` become `Int128` and `U128`, types of 128 bits. Rust `Error` becomes the type `Error` in [Errors](#errors). Whole-number values have no unit; `Write_Feet_Inches` takes inches.

An error is a value, not an exception. A parser or fraction function returns a discriminated result record (`Int_Result`, `Fraction_Result`, `Mixed_Result`, `Float_Result`, `Count_Result`). Check `Ok` before you read `Value`. A writer is a procedure. It fills the buffer `Out_Buf` and sets `Result`, a `Text_Result` or `Decimal_Result`. The text is the first `Result.Len` characters of the buffer. If the buffer is too short, `Result` holds a `Length` error and the buffer stays unchanged.

The examples below use `Buf : String (1 .. 200)` and `Result : Text_Result`. They use `Ada.Text_IO` and `Ricemath_Numconv` with `use` clauses. `Int128'Image` puts a space before a positive number, so a positive number prints with a space first.

### `Write_Roman`

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Call:** `Roman.Write_Roman (Value, Out_Buf, Result)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Value` | `U16` | none | The number | 1 to 3999 |
| `Out_Buf` | `String` | characters | Buffer for the text | At least 15 characters |
| `Result` | `Text_Result` | none | `out` parameter: the outcome | none |

**Result:** the text, in upper case.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Invalid_Input`, name `value` | The value is 0 or above 3999 | Use 1 to 3999 |
| `Write` | The text does not fit in the buffer | Give a buffer of 15 characters |

**Example:**

```ada
Roman.Write_Roman (1994, Buf, Result);
Put_Line (Buf (1 .. Result.Len));
```

Printed output: `MCMXCIV`

**Method:** The greedy method with a fixed table of parts.

### `Parse_Roman`

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Call:** `Roman.Parse_Roman (Text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Text` | `String` | none | A Roman numeral in upper case | Standard form, `I` to `MMMCMXCIX` |

**Result:** an `Int_Result`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Invalid_Input`, name `text` | The text is not standard, for example `IIII` or `IC` | Use the standard form |

**Example:**

```ada
Put_Line (Int128'Image (Roman.Parse_Roman ("MCMXCIV").Value));
```

Printed output: ` 1994`

**Method:** It adds the parts, writes the sum again with `Write_Roman` and compares the two texts.

### `Write_Cardinal`

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Call:** `Words.Write_Cardinal (Value, Out_Buf, Result)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Value` | `Int128` | none | The number | 128 signed bits |
| `Out_Buf` | `String` | characters | Buffer for the text | Long enough for the text |
| `Result` | `Text_Result` | none | `out` parameter: the outcome | none |

**Result:** the words, in the short scale, without `and`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Length`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```ada
Words.Write_Cardinal (-121, Buf, Result);
Put_Line (Buf (1 .. Result.Len));
```

Printed output: `minus one hundred twenty-one`

**Method:** Groups of one thousand, each with its scale name through undecillion.

### `Write_Ordinal`

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Call:** `Words.Write_Ordinal (Value, Out_Buf, Result)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Value` | `U128` | none | The position | 0 to 2^128-1 |
| `Out_Buf` | `String` | characters | Buffer for the text | Long enough for the text |
| `Result` | `Text_Result` | none | `out` parameter: the outcome | none |

**Result:** the words.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Length`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```ada
Words.Write_Ordinal (21, Buf, Result);
Put_Line (Buf (1 .. Result.Len));
```

Printed output: `twenty-first`

**Method:** The cardinal words, with the last word changed to its ordinal form.

### `Write_Ordinal_Number`

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Call:** `Words.Write_Ordinal_Number (Value, Out_Buf, Result)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Value` | `U128` | none | The position | 0 to 2^128-1 |
| `Out_Buf` | `String` | characters | Buffer for the text | Long enough for the text |
| `Result` | `Text_Result` | none | `out` parameter: the outcome | none |

**Result:** the digits and the suffix.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Length`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```ada
Words.Write_Ordinal_Number (21, Buf, Result);
Put_Line (Buf (1 .. Result.Len));
```

Printed output: `21st`

**Method:** The decimal digits, then `th` for 11 to 13 modulo 100, otherwise `st`, `nd` or `rd` for a last digit of 1, 2 or 3, otherwise `th`.

### `Parse_Cardinal`

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Call:** `Parse.Parse_Cardinal (Text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Text` | `String` | none | English number words, for example `minus one hundred twenty-one` | The exact form that `Write_Cardinal` writes; the value must fit in 128 signed bits |

**Result:** an `Int_Result`. When `Ok` is true, `Value` is an `Int128`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Invalid_Input`, name `text` | The text is not in the standard form | Use lowercase words, single spaces, no `and` |
| `Overflow` | The value does not fit in 128 signed bits | Use a smaller number |

**Example:**

```ada
Put_Line (Int128'Image (Parse.Parse_Cardinal ("minus one hundred twenty-one").Value));
```

Printed output: `-121`

**Method:** The sum of group × 1000^k, with the sign of the prefix. Each step is range checked.

### `Write_Radix`

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Call:** `Radix.Write_Radix (Value, Base, Out_Buf, Result)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Value` | `Int128` | none | The number | 128 signed bits |
| `Base` | `Base_Type` | none | The base | 2 to 36 |
| `Out_Buf` | `String` | characters | Buffer for the text | Long enough for the text |
| `Result` | `Text_Result` | none | `out` parameter: the outcome | none |

**Result:** the text, in lower case.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Invalid_Input`, name `base` | The base is not from 2 to 36 | Use a base from 2 to 36 |
| `Length`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```ada
Radix.Write_Radix (255, 16, Buf, Result);
Put_Line (Buf (1 .. Result.Len));
```

Printed output: `ff`

**Method:** Repeated division by the base.

### `Parse_Radix`

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Call:** `Radix.Parse_Radix (Text, Base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Text` | `String` | none | Digits, in either case, with an optional sign | Digits below the base |
| `Base` | `Base_Type` | none | The base | 2 to 36 |

**Result:** an `Int_Result`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Invalid_Input`, name `base` or `text` | Bad base, or a digit that the base does not permit | Check the base and the digits |
| `Overflow` | The value does not fit in 128 signed bits | Use fewer digits |

**Example:**

```ada
Put_Line (Int128'Image (Radix.Parse_Radix ("ff", 16).Value));
```

Printed output: ` 255`

**Method:** Horner's rule with a range check at each step.

### `Write_Negative_Radix`

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Call:** `Radix.Write_Negative_Radix (Value, Base, Out_Buf, Result)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Value` | `Int128` | none | The number | 128 signed bits |
| `Base` | `Base_Type` | none | The size of the negative base: 2 means base -2 | 2 to 36 |
| `Out_Buf` | `String` | characters | Buffer for the text | Long enough for the text |
| `Result` | `Text_Result` | none | `out` parameter: the outcome | none |

**Result:** the text, in lower case.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Invalid_Input`, name `base` | The base is not from 2 to 36 | Use a base from 2 to 36 |
| `Length`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```ada
Radix.Write_Negative_Radix (-2, 2, Buf, Result);
Put_Line (Buf (1 .. Result.Len));
```

Printed output: `10`

**Method:** Repeated division by the negative base, with a remainder that is not negative.

### `Parse_Negative_Radix`

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Call:** `Radix.Parse_Negative_Radix (Text, Base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Text` | `String` | none | Digits, with no sign | Digits below the base |
| `Base` | `Base_Type` | none | The size of the negative base: 2 means base -2 | 2 to 36 |

**Result:** an `Int_Result`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Invalid_Input`, name `base` or `text` | Bad base, or a digit that the base does not permit | Check the base and the digits |
| `Overflow` | The value does not fit in 128 signed bits | Use fewer digits |

**Example:**

```ada
Put_Line (Int128'Image (Radix.Parse_Negative_Radix ("110", 2).Value));
```

Printed output: ` 2`

**Method:** Horner's rule with the negative base and a range check at each step.

### `Write_Balanced_Ternary`

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Call:** `Radix.Write_Balanced_Ternary (Value, Out_Buf, Result)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Value` | `Int128` | none | The number | 128 signed bits |
| `Out_Buf` | `String` | characters | Buffer for the text | Long enough for the text |
| `Result` | `Text_Result` | none | `out` parameter: the outcome | none |

**Result:** the text.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Length`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```ada
Radix.Write_Balanced_Ternary (5, Buf, Result);
Put_Line (Buf (1 .. Result.Len));
```

Printed output: `+--`

**Method:** Repeated division by 3, with remainders -1, 0 and 1.

### `Parse_Balanced_Ternary`

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Call:** `Radix.Parse_Balanced_Ternary (Text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `Text` | `String` | none | Digits `-`, `0` and `+` | Only these three characters |

**Result:** an `Int_Result`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `Invalid_Input`, name `text` | A character is not `-`, `0` or `+` | Use only these characters |
| `Overflow` | The value does not fit in 128 signed bits | Use fewer digits |

**Example:**

```ada
Put_Line (Int128'Image (Radix.Parse_Balanced_Ternary ("+--").Value));
```

Printed output: ` 5`

**Method:** Horner's rule with base 3 and a range check at each step.

### `Decimal_Text_To_Fraction`

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Call:** `Fraction.Decimal_Text_To_Fraction (Text : String) return Fraction_Result`

**Inputs:** `Text` (`String`, no unit, decimal text with optional sign, point, and exponent).

**Result:** `Fraction_Result` (`Value : Fraction_Value` with `Num : Int128`, `Den : U128`).

**Errors:** `Invalid_Input` (`text`), `Overflow`.

### `Float_To_Fraction_Exact`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Call:** `Fraction.Float_To_Fraction_Exact (X : Long_Float) return Fraction_Result`

**Inputs:** `X` (`Long_Float`, no unit, finite).

**Result:** `Fraction_Result` in lowest terms.

**Errors:** `Invalid_Input` (`x` is NaN or infinite), `Overflow`.

### `Best_Fraction`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Call:** `Fraction.Best_Fraction (X : Long_Float; Max_Denominator : U64) return Fraction_Result`

**Inputs:** `X` (`Long_Float`, no unit, finite), `Max_Denominator` (`U64`, no unit, at least 1).

**Result:** `Fraction_Result` in lowest terms. Ties go to the smaller denominator.

**Errors:** `Invalid_Input` (`x` or `max_denominator`), `Overflow`.

### `Best_Fraction_Exact`

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Call:** `Fraction.Best_Fraction_Exact (Num : Int128; Den : U128; Max_Denominator : U64) return Fraction_Result`

**Inputs:** `Num` (`Int128`, no unit), `Den` (`U128`, no unit, at least 1), `Max_Denominator` (`U64`, no unit, at least 1).

**Result:** `Fraction_Result` in lowest terms.

**Errors:** `Invalid_Input` (`den` or `max_denominator`), `Overflow`.

### `Best_Fraction_Text`

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Call:** `Fraction.Best_Fraction_Text (Text : String; Max_Denominator : U64) return Fraction_Result`

**Inputs:** `Text` (`String`, no unit, decimal text), `Max_Denominator` (`U64`, no unit, at least 1).

**Result:** `Fraction_Result` in lowest terms.

**Errors:** `Invalid_Input`, `Overflow`.

### `Nearest_Fraction_Of`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Call:** `Fraction.Nearest_Fraction_Of (X : Long_Float; Denominator : U64) return Mixed_Result`

**Inputs:** `X` (`Long_Float`, no unit, finite), `Denominator` (`U64`, no unit, at least 1).

**Result:** `Mixed_Result` (`Value : Mixed_Value` with `Whole : Int128`, `Num : Int128`, `Den : U128`).

**Errors:** `Invalid_Input` (`x` or `denominator`), `Overflow`.

### `Nearest_Fraction_Error`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Call:** `Fraction.Nearest_Fraction_Error (X : Long_Float; Denominator : U64) return Float_Result`

**Inputs:** `X` (`Long_Float`, no unit, finite), `Denominator` (`U64`, no unit, at least 1).

**Result:** `Float_Result` (`Value : Long_Float`).

**Errors:** Same as `Nearest_Fraction_Of`.

### `Write_Mixed`

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Call:** `Fraction.Write_Mixed (Num : Int128; Den : U128; Out_Buf : in out String; Result : out Text_Result)`

**Inputs:** `Num` (`Int128`, no unit), `Den` (`U128`, no unit, at least 1), `Out_Buf` (`String`, characters), `Result` (`out Text_Result`).

**Result:** Text in `Out_Buf (Out_Buf'First .. Out_Buf'First + Result.Len - 1)`.

**Errors:** `Invalid_Input` (`den` is 0), `Length` (`Out_Buf` too short).

### `Write_Fraction`

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Call:** `Fraction.Write_Fraction (Num : Int128; Den : U128; Out_Buf : in out String; Result : out Text_Result)`

**Inputs:** `Num` (`Int128`, no unit), `Den` (`U128`, no unit, at least 1), `Out_Buf` (`String`, characters), `Result` (`out Text_Result`).

**Result:** Text in `Out_Buf`.

**Errors:** `Invalid_Input` (`den` is 0), `Length` (`Out_Buf` too short).

### `Parse_Fraction`

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Call:** `Fraction.Parse_Fraction (Text : String) return Fraction_Result`

**Inputs:** `Text` (`String`, no unit, UTF-8 fraction, mixed number, integer, or vulgar fraction).

**Result:** `Fraction_Result` in lowest terms.

**Errors:** `Invalid_Input` (`text` or `den`), `Overflow`.

### `Is_Terminating_Decimal`

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Call:** `Fraction.Is_Terminating_Decimal (Den : U128) return Boolean`

**Inputs:** `Den` (`U128`, no unit, reduced denominator).

**Result:** `Boolean` (`False` for 0).

**Errors:** None.

### `Decimal_Digits_Needed`

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Call:** `Fraction.Decimal_Digits_Needed (Den : U128) return Count_Result`

**Inputs:** `Den` (`U128`, no unit, reduced denominator).

**Result:** `Count_Result` (`Value : Natural`).

**Errors:** `Invalid_Input` (`den` is 0 or has a prime factor other than 2 and 5).

### `Fraction_To_Decimal_Text`

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Call:** `Fraction.Fraction_To_Decimal_Text (Num : Int128; Den : U128; Decimals : Natural; Mode : Rounding; Out_Buf : in out String; Result : out Decimal_Result)`

**Inputs:** `Num` (`Int128`, no unit), `Den` (`U128`, no unit, at least 1), `Decimals` (`Natural`, no unit, 0 to 100), `Mode` (`Rounding`: `Half_Even`, `Half_Up`, or `Toward_Zero`), `Out_Buf` (`String`, characters), `Result` (`out Decimal_Result`).

**Result:** `Decimal_Result` with `Len` and `Exact`.

**Errors:** `Invalid_Input` (`den` or `digits`), `Overflow`, `Length`.

### `Write_Feet_Inches`

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Call:** `Fraction.Write_Feet_Inches (Total_Inches : Long_Float; Denominator : U64; Out_Buf : in out String; Result : out Text_Result)`

**Inputs:** `Total_Inches` (`Long_Float`, unit: inches, finite), `Denominator` (`U64`, no unit, at least 1), `Out_Buf` (`String`, characters), `Result` (`out Text_Result`).

**Result:** Text in `Out_Buf`.

**Errors:** Same as `Nearest_Fraction_Of`, plus `Length`.

## Errors

An error is a value of the type `Error`. Its field `Kind` tells which error it is. There are 4 kinds. `Error_Text` gives the text, the same as the Rust `Display` text.

| Kind | Fields | Text |
| --- | --- | --- |
| `Invalid_Input` | `Name`, `Reason` | `<name>: <reason>` |
| `Length` | `Length_Name`, `Expected`, `Found` | `<name>: length <found>, expected <expected>` |
| `Overflow` | `Fn` | `<function>: the value does not fit` |
| `Write` | none | `the writer reported an error` |

## Number types

The Ada subprograms take the steps of the Rust code with the same integer types. Rust `i128` is `Int128`, `u128` is `U128`, `u16` is `U16`, `u32` is `Base_Type`, `u64` is `U64`, and `f64` is `Long_Float`. Names and reasons in errors are `Label` values. Use `Image` to get a `String` from a `Label`.

## Accuracy

All integer results and exact fractions are exact. `Nearest_Fraction_Error` is exact in integers and rounded once to the nearest `Long_Float`, as in the Rust core, so a small error is correct.

## Example

The example code is in `ada/examples/numconv_example.adb`.

```ada
declare
   Words : constant Int_Result :=
     Parse.Parse_Cardinal ("minus one hundred twenty-one");
begin
   if Words.Ok then
      Say
        ("value = "
         & Ada.Strings.Fixed.Trim
             (Int128'Image (Words.Value), Ada.Strings.Left));
   else
      Say ("error: " & Error_Text (Words.Err));
   end if;
end;
declare
   Buf    : String (1 .. 32);
   Result : Text_Result;
begin
   Roman.Write_Roman (1994, Buf, Result);
   if Result.Ok then
      Say ("roman = " & Buf (1 .. Result.Len));
   end if;
   Radix.Write_Radix (255, 16, Buf, Result);
   if Result.Ok then
      Say ("hex = " & Buf (1 .. Result.Len));
   end if;
end;
declare
   Bad : constant Int_Result := Roman.Parse_Roman ("IIII");
begin
   if not Bad.Ok then
      Say ("error: " & Error_Text (Bad.Err));
   end if;
end;
```

<!-- expected output of ada/examples/numconv_example.adb -->

```text
value = -121
roman = MCMXCIV
hex = ff
error: text: must be a standard Roman numeral from I to MMMCMXCIX
```

## Release notes

Parts 1 to 5 of the Ada port are done, including the 14 fraction subprograms. The version is 0.1.0.

## Help

Read the comment above each subprogram in the package specifications. Report a fault with the input text and the error text.

## Technical notes

For `ada/examples/numconv_example.adb`:
The Ada tests replay the same fixture rows as the Rust tests.

The AUnit test `Example equals document` runs it and keeps this document equal to it. If one line differs, the test names the line of this document.

The code uses `Ada.Numerics.Generic_Elementary_Functions` for all maths and has no heap allocation. The Rust code in `src/` is the reference for each rule. Build output goes to `target/ada`.

### Tests

The Ada tests are AUnit tests in `ada/tests/`. They replay the rows of `tests/fixtures/values.tsv` and `tests/fixtures/fraction.tsv`. The Ada steps of `tools/gate.sh` build the crate with warnings as errors, then run `gnatformat`, `gnatcheck`, `gnatprove` at level 2 (silver) and the AUnit tests.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
