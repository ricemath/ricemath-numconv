# ricemath-numconv for COBOL

**Languages:** [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-numconv/blob/main/docs/pages/under-construction.md#vb)

Turn whole numbers and fractions into text and text back into numbers.
Write Roman numerals, English names, digits in many bases, and mixed numbers.
All whole-number values and bases have no units; `rm_numconv_write_feet_inches` takes inches.


## Install

Build from a source checkout. Rust, Cargo and GnuCOBOL 3 or later (`cobc`) are required.
Run these commands at the root of the checkout. The build uses no network.

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
bash cobol/run-tests.sh
```

Copy the folder `cobol/copy` to your project. It holds the copybooks:
`RMSTATUS` (status codes), `RMI128` and `RMU128` (the 128-bit number structs),
`RMDETAIL` (the error detail struct), `RMFRAC` (fraction structs and rounding codes) and `RMCONST` (ranges).

Compile your program with a static call and link the C library:

```sh
cobc -x -free -fstatic-call -I cobol/copy -L target/release -l ricemath_numconv_capi -o prog prog.cob
```

At run time the shared library must be on `LD_LIBRARY_PATH`.
Use a 64-bit Linux or macOS host with an x86-64 or Arm CPU.
The two 64-bit parts of a 128-bit number go in two registers on these systems.
Windows x86-64 passes such a struct by address, so this binding does not work there.

## Example

```cobol
IDENTIFICATION DIVISION.
PROGRAM-ID. ROMAN.
DATA DIVISION.
WORKING-STORAGE SECTION.
COPY RMSTATUS.
COPY RMI128.
01  WS-OUT        PIC X(200).
01  WS-NEEDED     BINARY-C-LONG UNSIGNED.
01  WS-STATUS     BINARY-LONG.
01  WS-ROMAN-IN   BINARY-SHORT UNSIGNED VALUE 2026.
01  WS-TEXT       PIC X(2) VALUE "ff".
01  WS-BASE       BINARY-LONG UNSIGNED VALUE 16.
01  WS-LEN        BINARY-C-LONG UNSIGNED VALUE 2.
01  WS-NUMBER     PIC -(5)9.
PROCEDURE DIVISION.
    CALL "rm_numconv_write_roman" USING
        BY VALUE WS-ROMAN-IN
        BY REFERENCE WS-OUT
        BY VALUE LENGTH OF WS-OUT
        BY REFERENCE WS-NEEDED
        BY VALUE 0
        RETURNING WS-STATUS
    DISPLAY WS-OUT(1:WS-NEEDED)
    MOVE -1 TO RM-I128-HIGH
    MOVE 18446744073709551495 TO RM-I128-LOW
    CALL "rm_numconv_write_cardinal" USING
        BY VALUE RM-I128-HIGH
        BY VALUE RM-I128-LOW
        BY REFERENCE WS-OUT
        BY VALUE LENGTH OF WS-OUT
        BY REFERENCE WS-NEEDED
        BY VALUE 0
        RETURNING WS-STATUS
    DISPLAY WS-OUT(1:WS-NEEDED)
    MOVE 0 TO RM-I128-HIGH
    MOVE 255 TO RM-I128-LOW
    CALL "rm_numconv_write_radix" USING
        BY VALUE RM-I128-HIGH
        BY VALUE RM-I128-LOW
        BY VALUE WS-BASE
        BY REFERENCE WS-OUT
        BY VALUE LENGTH OF WS-OUT
        BY REFERENCE WS-NEEDED
        BY VALUE 0
        RETURNING WS-STATUS
    DISPLAY WS-OUT(1:WS-NEEDED)
    CALL "rm_numconv_parse_radix" USING
        BY REFERENCE WS-TEXT
        BY VALUE WS-LEN
        BY VALUE WS-BASE
        BY REFERENCE RM-I128
        BY VALUE 0
        RETURNING WS-STATUS
    MOVE RM-I128-LOW TO WS-NUMBER
    DISPLAY FUNCTION TRIM(WS-NUMBER)
    STOP RUN.
```

Output:

```text
MMXXVI
minus one hundred twenty-one
ff
255
```

The last argument of each call is the optional `RmDetail` struct.
`BY VALUE 0` means no detail.

Fraction example (displays `22/7`):

```cobol
    MOVE 3.141592653589793 TO WS-X
    MOVE 10 TO WS-LIMIT
    CALL "rm_numconv_best_fraction" USING
        BY VALUE WS-X
        BY VALUE WS-LIMIT
        BY REFERENCE RM-FRACTION-NUM
        BY REFERENCE RM-FRACTION-DEN
        BY VALUE 0
        RETURNING WS-STATUS
    CALL "rm_numconv_write_fraction" USING
        BY VALUE RM-FRACTION-NUM-HIGH
        BY VALUE RM-FRACTION-NUM-LOW
        BY VALUE RM-FRACTION-DEN-HIGH
        BY VALUE RM-FRACTION-DEN-LOW
        BY REFERENCE WS-OUT
        BY VALUE LENGTH OF WS-OUT
        BY REFERENCE WS-NEEDED
        BY VALUE 0
        RETURNING WS-STATUS
    DISPLAY WS-OUT(1:WS-NEEDED)
```

## Errors

Each call returns a status. `RM-NUMCONV-OK` (0) means success.
A bad input gives a status that is not 0, and the program continues.
The statuses are `RM-NUMCONV-INVALID` (1), `RM-NUMCONV-LENGTH` (2),
`RM-NUMCONV-OVERFLOW` (3), `RM-NUMCONV-NULL` (4) and `RM-NUMCONV-INTERNAL` (5).
`LENGTH` means the output buffer is too short. `needed` then holds the size to use.
Pass `BY REFERENCE RM-DETAIL` as the last argument to learn more.
It holds the kind, the argument name and the reason (a pointer and a length each).

## Inputs and results

A whole number is a 128-bit value in two parts: a signed 64-bit `HIGH` and an unsigned 64-bit `LOW`.
For a number from 0 to 2^63 - 1, set `HIGH` to 0 and `LOW` to the number.
For a negative number n from -2^63 up, set `HIGH` to -1 and `LOW` to 2^64 + n.
For a big number, read it from decimal text with `rm_numconv_parse_radix` and base 10.
COBOL has no 128-bit number type, and a 39-digit number does not fit in a COBOL field.
Write calls fill a buffer of the caller (`out` and `size`) and give the length in `needed`.
Text is in bytes, with no end mark: give its length.

Every function can be called from COBOL, with no wrapper. No function takes a callback.
The fraction functions use a double (`USAGE FLOAT-LONG`, passed `BY VALUE`) and an unsigned 64-bit limit (`BINARY-DOUBLE UNSIGNED`, `BY VALUE`).
A fraction is a signed 128-bit numerator and an unsigned 128-bit denominator. The copybook `RMFRAC.cpy` has the fields and the rounding codes.
A double from text: call the C function `sscanf` with `"%lf"` and a zero byte at the end. `FUNCTION NUMVAL-F` can be one bit off.

## Functions

The test program `tests/fractions.cob` replays `tests/fixtures/fraction.tsv` through all 14 fraction functions and checks the error cases. The test `tests/coverage.sh` reads the C header and fails when a function has no section here or no call in a test.

### `rm_numconv_write_roman`

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Call:** `CALL "rm_numconv_write_roman" USING value (BY VALUE, BINARY-SHORT UNSIGNED), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `value` is a whole number from 1 to 3999 (no unit).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-INVALID` if `value` is outside 1 to 3999; `RM-NUMCONV-LENGTH` if `out` is too short; `RM-NUMCONV-NULL` if `needed` is null.

### `rm_numconv_parse_roman`

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Call:** `CALL "rm_numconv_parse_roman" USING input, length (BY VALUE), out (BINARY-SHORT UNSIGNED), detail RETURNING status`

**Inputs:** `input` is the text and `length` is its length in bytes (no unit).

**Result:** `status`. The number is in `out`.

**Errors:** `RM-NUMCONV-INVALID` for non-standard text; `RM-NUMCONV-LENGTH`; `RM-NUMCONV-NULL`.

### `rm_numconv_write_cardinal`

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Call:** `CALL "rm_numconv_write_cardinal" USING value high, value low (both BY VALUE), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `value` is a signed 128-bit whole number (`RM-I128-HIGH`, `RM-I128-LOW`, no unit).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-LENGTH` if `out` is too short; `RM-NUMCONV-NULL`.

### `rm_numconv_write_ordinal`

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Call:** `CALL "rm_numconv_write_ordinal" USING value high, value low (both BY VALUE, unsigned), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `value` is an unsigned 128-bit whole number (`RM-U128-HIGH`, `RM-U128-LOW`, no unit).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-LENGTH` if `out` is too short; `RM-NUMCONV-NULL`.

### `rm_numconv_write_ordinal_number`

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Call:** `CALL "rm_numconv_write_ordinal_number" USING value high, value low (both BY VALUE, unsigned), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `value` is an unsigned 128-bit whole number (`RM-U128-HIGH`, `RM-U128-LOW`, no unit).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-LENGTH` if `out` is too short; `RM-NUMCONV-NULL`.

### `rm_numconv_parse_cardinal`

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Call:** `CALL "rm_numconv_parse_cardinal" USING input, length (BY VALUE), out (RM-I128), detail RETURNING status`

**Inputs:** `input` is the text and `length` is its length in bytes (no unit).

**Result:** `status`. The number is in `out`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_write_radix`

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Call:** `CALL "rm_numconv_write_radix" USING value high, value low (both BY VALUE), base (BY VALUE, BINARY-LONG UNSIGNED), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `value` (`RM-I128`, no unit), `base` (`BINARY-LONG UNSIGNED`, no unit, 2 to 36).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-INVALID` (`base` outside 2 to 36), `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_parse_radix`

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Call:** `CALL "rm_numconv_parse_radix" USING input, length (BY VALUE), base (BY VALUE), out (RM-I128), detail RETURNING status`

**Inputs:** `input`, `length` (bytes), `base` (`BINARY-LONG UNSIGNED`, no unit, 2 to 36).

**Result:** `status`. The number is in `out`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_write_negative_radix`

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Call:** `CALL "rm_numconv_write_negative_radix" USING value high, value low (both BY VALUE), base (BY VALUE, BINARY-LONG UNSIGNED), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `value` (`RM-I128`, no unit), `base` (`BINARY-LONG UNSIGNED`, no unit, magnitude 2 to 36 for base minus `base`).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_parse_negative_radix`

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Call:** `CALL "rm_numconv_parse_negative_radix" USING input, length (BY VALUE), base (BY VALUE), out (RM-I128), detail RETURNING status`

**Inputs:** `input`, `length` (bytes), `base` (`BINARY-LONG UNSIGNED`, no unit, magnitude 2 to 36 for base minus `base`).

**Result:** `status`. The number is in `out`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_write_balanced_ternary`

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Call:** `CALL "rm_numconv_write_balanced_ternary" USING value high, value low (both BY VALUE), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `value` (`RM-I128`, no unit).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_parse_balanced_ternary`

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Call:** `CALL "rm_numconv_parse_balanced_ternary" USING input, length (BY VALUE), out (RM-I128), detail RETURNING status`

**Inputs:** `input`, `length` (bytes).

**Result:** `status`. The number is in `out`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_decimal_text_to_fraction`

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Call:** `CALL "rm_numconv_decimal_text_to_fraction" USING input, length (BY VALUE), num (RM-FRACTION-NUM), den (RM-FRACTION-DEN), detail RETURNING status`

**Inputs:** `input` is decimal text and `length` is its length in bytes (no unit).

**Result:** `status`. The reduced fraction is in `num` and `den`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_float_to_fraction_exact`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Call:** `CALL "rm_numconv_float_to_fraction_exact" USING x (FLOAT-LONG, BY VALUE), num, den, detail RETURNING status`

**Inputs:** `x` is a finite double (no unit).

**Result:** `status`. The fraction is in `num` and `den`.

**Errors:** `RM-NUMCONV-INVALID` (NaN or infinity), `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-NULL`.

### `rm_numconv_best_fraction`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Call:** `CALL "rm_numconv_best_fraction" USING x (FLOAT-LONG, BY VALUE), max_denominator (BINARY-DOUBLE UNSIGNED, BY VALUE), num, den, detail RETURNING status`

**Inputs:** `x` is a finite double (no unit); `max_denominator` is at least 1 (no unit).

**Result:** `status`. The fraction is in `num` and `den`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-NULL`.

### `rm_numconv_best_fraction_exact`

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Call:** `CALL "rm_numconv_best_fraction_exact" USING in_num (two parts, BY VALUE), in_den (two parts, BY VALUE), max_denominator (BY VALUE), num, den, detail RETURNING status`

**Inputs:** `in_num` (`RM-I128`, no unit), `in_den` (`RM-U128`, no unit, at least 1), `max_denominator` (at least 1).

**Result:** `status`. The fraction is in `num` and `den`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-NULL`.

### `rm_numconv_best_fraction_text`

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Call:** `CALL "rm_numconv_best_fraction_text" USING input, length (BY VALUE), max_denominator (BY VALUE), num, den, detail RETURNING status`

**Inputs:** `input` is decimal text, `length` in bytes, `max_denominator` is at least 1 (no unit).

**Result:** `status`. The fraction is in `num` and `den`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_nearest_fraction_of`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Call:** `CALL "rm_numconv_nearest_fraction_of" USING x (FLOAT-LONG, BY VALUE), denominator (BY VALUE), whole (RM-I128), num (RM-I128), den (RM-U128), detail RETURNING status`

**Inputs:** `x` is a finite double (no unit); `denominator` is at least 1 (no unit).

**Result:** `status`. `whole`, `num` and `den`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-NULL`.

### `rm_numconv_nearest_fraction_error`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Call:** `CALL "rm_numconv_nearest_fraction_error" USING x (FLOAT-LONG, BY VALUE), denominator (BY VALUE), out (FLOAT-LONG), detail RETURNING status`

**Inputs:** `x` is a finite double (no unit); `denominator` is at least 1 (no unit).

**Result:** `status`. The signed error is in `out`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-NULL`.

### `rm_numconv_write_mixed`

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Call:** `CALL "rm_numconv_write_mixed" USING num (two parts, BY VALUE), den (two parts, BY VALUE), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `num` (`RM-I128`, no unit), `den` (`RM-U128`, no unit, at least 1).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_write_fraction`

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Call:** `CALL "rm_numconv_write_fraction" USING num (two parts, BY VALUE), den (two parts, BY VALUE), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `num` (`RM-I128`, no unit), `den` (`RM-U128`, no unit, at least 1).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_parse_fraction`

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Call:** `CALL "rm_numconv_parse_fraction" USING input, length (BY VALUE), num, den, detail RETURNING status`

**Inputs:** `input` is UTF-8 text and `length` is its length in bytes (no unit).

**Result:** `status`. The reduced fraction is in `num` and `den`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_is_terminating_decimal`

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Call:** `CALL "rm_numconv_is_terminating_decimal" USING den (two parts, BY VALUE), out (BINARY-CHAR UNSIGNED), detail RETURNING status`

**Inputs:** `den` (`RM-U128`, no unit, reduced denominator).

**Result:** `status`. `out` is 1 for yes and 0 for no.

**Errors:** `RM-NUMCONV-NULL`.

### `rm_numconv_decimal_digits_needed`

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Call:** `CALL "rm_numconv_decimal_digits_needed" USING den (two parts, BY VALUE), out (BINARY-LONG UNSIGNED), detail RETURNING status`

**Inputs:** `den` (`RM-U128`, no unit, reduced denominator).

**Result:** `status`. The count is in `out`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-NULL`.

### `rm_numconv_fraction_to_decimal_text`

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Call:** `CALL "rm_numconv_fraction_to_decimal_text" USING num (two parts, BY VALUE), den (two parts, BY VALUE), digits (BY VALUE), rounding (BY VALUE), out, size (BY VALUE), needed, exact (BINARY-CHAR UNSIGNED), detail RETURNING status`

**Inputs:** `num` (`RM-I128`), `den` (`RM-U128`, at least 1), `digits` (0 to 100), `rounding` (`RM-ROUND-HALF-EVEN` = 0, `RM-ROUND-HALF-UP` = 1, or `RM-ROUND-TOWARD-ZERO` = 2).

**Result:** `status`. The text is in `out`, its length in `needed`, and `exact` is 1 when no digit was lost.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

### `rm_numconv_write_feet_inches`

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Call:** `CALL "rm_numconv_write_feet_inches" USING total_inches (FLOAT-LONG, BY VALUE), denominator (BY VALUE), out, size (BY VALUE), needed, detail RETURNING status`

**Inputs:** `total_inches` is a finite double (unit: inches); `denominator` is at least 1 (no unit).

**Result:** `status`. The text is in `out` and its length is in `needed`.

**Errors:** `RM-NUMCONV-INVALID`, `RM-NUMCONV-OVERFLOW`, `RM-NUMCONV-LENGTH`, `RM-NUMCONV-NULL`.

## Release notes

Version 0.1.0 adds the 12 whole-number functions and the 14 fraction functions of the C header.
It keeps the 128-bit signed range and reports errors with a status.
English only. No currency.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/cobol)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
