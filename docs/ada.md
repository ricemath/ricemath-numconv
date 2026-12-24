# Ada library

**Languages:** [C](c-api.md) | [Go](go.md) | Ada

This library turns whole numbers into text and text back into whole numbers. It writes Roman numerals, English number names, and digits in many bases. The Ada crate `ricemath_numconv` is a native Ada 2022 port of every function of the Rust crate.

**What you can do with it:**

- Write a year as a Roman numeral, and read one back: [Write_Roman](#write_roman), [Parse_Roman](#parse_roman).
- Spell a number in English, for example for a cheque or a report: [Write_Cardinal](#write_cardinal).
- Spell a position in English ("twenty-first"): [Write_Ordinal](#write_ordinal).
- Write a position in short form ("21st"): [Write_Ordinal_Number](#write_ordinal_number).
- Read English number words back into a number: [Parse_Cardinal](#parse_cardinal).
- Convert a number to binary, octal, hexadecimal or any other base from 2 to 36, and back: [Write_Radix](#write_radix), [Parse_Radix](#parse_radix).
- Use unusual digit systems: base -2 and balanced ternary.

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

## Functions

| Rust function | Ada subprogram | Package |
| --- | --- | --- |
| `parse_cardinal` | `Parse_Cardinal` | `Ricemath_Numconv.Parse` |
| `write_radix` | `Write_Radix` | `Ricemath_Numconv.Radix` |
| `parse_radix` | `Parse_Radix` | `Ricemath_Numconv.Radix` |
| `write_negative_radix` | `Write_Negative_Radix` | `Ricemath_Numconv.Radix` |
| `parse_negative_radix` | `Parse_Negative_Radix` | `Ricemath_Numconv.Radix` |
| `write_balanced_ternary` | `Write_Balanced_Ternary` | `Ricemath_Numconv.Radix` |
| `parse_balanced_ternary` | `Parse_Balanced_Ternary` | `Ricemath_Numconv.Radix` |
| `write_roman` | `Write_Roman` | `Ricemath_Numconv.Roman` |
| `parse_roman` | `Parse_Roman` | `Ricemath_Numconv.Roman` |
| `write_cardinal` | `Write_Cardinal` | `Ricemath_Numconv.Words` |
| `write_ordinal` | `Write_Ordinal` | `Ricemath_Numconv.Words` |
| `write_ordinal_number` | `Write_Ordinal_Number` | `Ricemath_Numconv.Words` |

Rust `i128` and `u128` become `Int128` and `U128`, types of 128 bits. Rust `Error` becomes the type `Error` in [Errors](#errors). No value has a unit: all values are pure numbers.

An error is a value, not an exception. A parser returns an `Int_Result`. Check `Ok` before you read `Value`. A writer is a procedure. It fills the buffer `Out_Buf` and sets `Result`, a `Text_Result`. The text is the first `Result.Len` characters of the buffer. If the buffer is too short, `Result` holds a `Length` error and the buffer stays unchanged.

The examples below use `Buf : String (1 .. 200)` and `Result : Text_Result`. They use `Ada.Text_IO` and `Ricemath_Numconv` with `use` clauses. `Int128'Image` puts a space before a positive number, so a positive number prints with a space first.

### `Parse_Cardinal`

**In plain words:** Reads English number words and gives the number.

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

**In plain words:** Writes a number in digits of a base from 2 to 36.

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

**In plain words:** Reads digits of a base from 2 to 36 and gives the number.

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

**In plain words:** Writes a number in a negative base, for example base -2.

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

**In plain words:** Reads digits of a negative base and gives the number.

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

**In plain words:** Writes a number in balanced ternary with the digits `-`, `0` and `+`.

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

**In plain words:** Reads balanced ternary text and gives the number.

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

### `Write_Roman`

**In plain words:** Writes a year or a number as a Roman numeral.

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

**In plain words:** Reads a Roman numeral and gives the number.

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

**In plain words:** Spells a number in English, for example for a cheque.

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

**In plain words:** Spells a position in English, for example `twenty-first`.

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

**In plain words:** Writes a position in short form, for example `21st`.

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

## Errors

An error is a value of the type `Error`. Its field `Kind` tells which error it is. There are 4 kinds. `Error_Text` gives the text, the same as the Rust `Display` text.

| Kind | Fields | Text |
| --- | --- | --- |
| `Invalid_Input` | `Name`, `Reason` | `<name>: <reason>` |
| `Length` | `Length_Name`, `Expected`, `Found` | `<name>: length <found>, expected <expected>` |
| `Overflow` | `Fn` | `<function>: the value does not fit` |
| `Write` | none | `the writer reported an error` |

## Number types

The Ada subprograms take the steps of the Rust code with the same integer types. Rust `i128` is `Int128`, `u128` is `U128`, `u16` is `U16` and `u32` is `Base_Type`. Names and reasons in errors are `Label` values. Use `Image` to get a `String` from a `Label`. The Ada tests replay the same fixture rows as the Rust tests.

## Accuracy

All results are exact whole numbers or exact text. There is no rounding.

## Example

The example code is in `ada/examples/numconv_example.adb`. The AUnit test `Example equals document` runs it and keeps this document equal to it. If one line differs, the test names the line of this document.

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

## Tests

The Ada tests are AUnit tests in `ada/tests/`. They replay the rows of `tests/fixtures/values.tsv`. The Ada steps of `tools/gate.sh` build the crate with warnings as errors, then run `gnatformat`, `gnatcheck`, `gnatprove` at level 2 (silver) and the AUnit tests.

## Release notes

Parts 1 to 5 of the Ada port are done. The crate version is `0.1.0`. Nothing is published.

## Help

Read the comment above each subprogram in the package specifications. Report a fault with the input text and the error text.

## Technical notes

The code uses `Ada.Numerics.Generic_Elementary_Functions` for all maths and has no heap allocation. The Rust code in `src/` is the reference for each rule. Build output goes to `target/ada`.

---

https://justanyone.com

<!-- user-page -->
