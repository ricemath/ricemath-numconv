# ricemath-numconv for COBOL

Turn whole numbers into text and text back into whole numbers.
Write Roman numerals, English names, and digits in many bases.
All values and bases have no units.

Languages: [Rust](../docs/pages/functions.md) | [C](../docs/c-api.md) | [Python](../python/README.md) | [R](../r/README.md) | [Fortran](../fortran/README.md) | [C# and .NET](../csharp/README.md) | COBOL

## Install

Build from a source checkout. Rust, Cargo and GnuCOBOL 3 or later (`cobc`) are required.
Run these commands at the root of the checkout. The build uses no network.

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
bash cobol/run-tests.sh
```

Copy the folder `cobol/copy` to your project. It holds the copybooks:
`RMSTATUS` (status codes), `RMI128` and `RMU128` (the 128-bit number structs),
`RMDETAIL` (the error detail struct) and `RMCONST` (ranges).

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

### `rm_numconv_write_roman`

Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

`CALL "rm_numconv_write_roman" USING <value (BY VALUE, BINARY-SHORT UNSIGNED)>, out, size, needed, detail RETURNING status`

Inputs: `value` is a whole number from 1 to 3999.

Result: `status`. The text is in `out` and its length is in `needed`. Inputs and results have no units.

### `rm_numconv_write_cardinal`

Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

`CALL "rm_numconv_write_cardinal" USING <value high, value low (both BY VALUE)>, out, size, needed, detail RETURNING status`

Inputs: `value` is a signed 128-bit whole number, given as two 64-bit parts (`RM-I128-HIGH`, `RM-I128-LOW`).

Result: `status`. The text is in `out` and its length is in `needed`. Inputs and results have no units.

### `rm_numconv_write_ordinal`

Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

`CALL "rm_numconv_write_ordinal" USING <value high, value low (both BY VALUE, unsigned)>, out, size, needed, detail RETURNING status`

Inputs: `value` is a whole number from 0 up, given as two unsigned 64-bit parts (`RM-U128-HIGH`, `RM-U128-LOW`).

Result: `status`. The text is in `out` and its length is in `needed`. Inputs and results have no units.

### `rm_numconv_write_ordinal_number`

Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

`CALL "rm_numconv_write_ordinal_number" USING <value high, value low (both BY VALUE, unsigned)>, out, size, needed, detail RETURNING status`

Inputs: `value` is a whole number from 0 up, given as two unsigned 64-bit parts (`RM-U128-HIGH`, `RM-U128-LOW`).

Result: `status`. The text is in `out` and its length is in `needed`. Inputs and results have no units.

### `rm_numconv_write_radix`

Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

`CALL "rm_numconv_write_radix" USING <value high, value low (both BY VALUE), base (BY VALUE, BINARY-LONG UNSIGNED)>, out, size, needed, detail RETURNING status`

Inputs: `value` is a signed 128-bit whole number, given as two 64-bit parts (`RM-I128-HIGH`, `RM-I128-LOW`). `base` is a whole number from 2 to 36 (`BINARY-LONG UNSIGNED`).

Result: `status`. The text is in `out` and its length is in `needed`. Inputs and results have no units.

### `rm_numconv_write_negative_radix`

Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

`CALL "rm_numconv_write_negative_radix" USING <value high, value low (both BY VALUE), base (BY VALUE, BINARY-LONG UNSIGNED)>, out, size, needed, detail RETURNING status`

Inputs: `value` is a signed 128-bit whole number, given as two 64-bit parts (`RM-I128-HIGH`, `RM-I128-LOW`). `base` is a whole number from 2 to 36 (`BINARY-LONG UNSIGNED`). The actual base is minus `base`.

Result: `status`. The text is in `out` and its length is in `needed`. Inputs and results have no units.

### `rm_numconv_write_balanced_ternary`

Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

`CALL "rm_numconv_write_balanced_ternary" USING <value high, value low (both BY VALUE)>, out, size, needed, detail RETURNING status`

Inputs: `value` is a signed 128-bit whole number, given as two 64-bit parts (`RM-I128-HIGH`, `RM-I128-LOW`).

Result: `status`. The text is in `out` and its length is in `needed`. Inputs and results have no units.

### `rm_numconv_parse_roman`

Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

`CALL "rm_numconv_parse_roman" USING input, length (BY VALUE), out (BINARY-SHORT UNSIGNED), detail RETURNING status`

Inputs: `input` is the text and `length` is its length in bytes. Use the form described above.

Result: `status`. The number is in `out`. Inputs and results have no units.

### `rm_numconv_parse_cardinal`

Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `rm_numconv_write_cardinal` wrote.

`CALL "rm_numconv_parse_cardinal" USING input, length (BY VALUE), out (RM-I128), detail RETURNING status`

Inputs: `input` is the text and `length` is its length in bytes. Use the form described above.

Result: `status`. The number is in `out`. Inputs and results have no units.

### `rm_numconv_parse_radix`

Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

`CALL "rm_numconv_parse_radix" USING input, length (BY VALUE), base (BY VALUE), out (RM-I128), detail RETURNING status`

Inputs: `input` is the text and `length` is its length in bytes. Use the form described above. `base` is a whole number from 2 to 36 (`BINARY-LONG UNSIGNED`).

Result: `status`. The number is in `out`. Inputs and results have no units.

### `rm_numconv_parse_negative_radix`

Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

`CALL "rm_numconv_parse_negative_radix" USING input, length (BY VALUE), base (BY VALUE), out (RM-I128), detail RETURNING status`

Inputs: `input` is the text and `length` is its length in bytes. Use the form described above. `base` is a whole number from 2 to 36 (`BINARY-LONG UNSIGNED`). The actual base is minus `base`.

Result: `status`. The number is in `out`. Inputs and results have no units.

### `rm_numconv_parse_balanced_ternary`

Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

`CALL "rm_numconv_parse_balanced_ternary" USING input, length (BY VALUE), out (RM-I128), detail RETURNING status`

Inputs: `input` is the text and `length` is its length in bytes. Use the form described above.

Result: `status`. The number is in `out`. Inputs and results have no units.

## Fraction functions

The test program `tests/fractions.cob` replays `tests/fixtures/fraction.tsv` through all 14 functions and checks the error cases. The test `tests/coverage.sh` reads the C header and fails when a function has no section here or no call in a test.

### `rm_numconv_write_mixed`

Writes a fraction as a mixed number such as `133 15/26`.

`CALL "rm_numconv_write_mixed" USING num (two parts, BY VALUE), den (two parts, BY VALUE), out, size, needed, detail RETURNING status`

Inputs: `num` is a signed 128-bit whole number. `den` is an unsigned 128-bit whole number and must not be 0.

Result: `status`. The text is in `out` and its length is in `needed`. A bad input gives a status that is not 0.

### `rm_numconv_write_fraction`

Writes a fraction such as `37/16`.

`CALL "rm_numconv_write_fraction" USING num (two parts, BY VALUE), den (two parts, BY VALUE), out, size, needed, detail RETURNING status`

Inputs: `num` is a signed 128-bit whole number. `den` is an unsigned 128-bit whole number and must not be 0.

Result: `status`. The text is in `out` and its length is in `needed`. A bad input gives a status that is not 0.

### `rm_numconv_decimal_text_to_fraction`

Reads a decimal text such as `1.50` as the exact fraction `3/2`.

`CALL "rm_numconv_decimal_text_to_fraction" USING input, length (BY VALUE), num (RM-FRACTION-NUM), den (RM-FRACTION-DEN), detail RETURNING status`

Inputs: `input` is the text and `length` is its length in bytes.

Result: `status`. The fraction is in `num` and `den`, reduced. A bad input gives a status that is not 0.

### `rm_numconv_float_to_fraction_exact`

Gives the exact fraction of the bits of a double.

`CALL "rm_numconv_float_to_fraction_exact" USING x (FLOAT-LONG, BY VALUE), num, den, detail RETURNING status`

Inputs: `x` is a finite double.

Result: `status`. The fraction is in `num` and `den`. A bad input gives a status that is not 0.

### `rm_numconv_best_fraction`

Finds the nearest fraction of a double with a denominator up to a limit.

`CALL "rm_numconv_best_fraction" USING x (FLOAT-LONG, BY VALUE), max_denominator (BINARY-DOUBLE UNSIGNED, BY VALUE), num, den, detail RETURNING status`

Inputs: `x` is a finite double. The limit is 1 or more.

Result: `status`. The fraction is in `num` and `den`. A bad input gives a status that is not 0.

### `rm_numconv_best_fraction_exact`

Finds the nearest fraction of an exact fraction with a denominator up to a limit.

`CALL "rm_numconv_best_fraction_exact" USING in_num (two parts, BY VALUE), in_den (two parts, BY VALUE), max_denominator (BY VALUE), num, den, detail RETURNING status`

Inputs: `in_den` must not be 0. The limit is 1 or more.

Result: `status`. The fraction is in `num` and `den`. A bad input gives a status that is not 0.

### `rm_numconv_best_fraction_text`

Finds the nearest fraction of a decimal text with a denominator up to a limit.

`CALL "rm_numconv_best_fraction_text" USING input, length (BY VALUE), max_denominator (BY VALUE), num, den, detail RETURNING status`

Inputs: `input` is a decimal text. The limit is 1 or more.

Result: `status`. The fraction is in `num` and `den`. A bad input gives a status that is not 0.

### `rm_numconv_nearest_fraction_of`

Splits a double into a whole part and a fraction with a given denominator.

`CALL "rm_numconv_nearest_fraction_of" USING x (FLOAT-LONG, BY VALUE), denominator (BY VALUE), whole (RM-I128), num (RM-I128), den (RM-U128), detail RETURNING status`

Inputs: `x` is a finite double. The denominator is 1 or more.

Result: `status`. `whole`, `num` and `den`. A bad input gives a status that is not 0.

### `rm_numconv_nearest_fraction_error`

Gives the error of the nearest fraction with a given denominator, as a double.

`CALL "rm_numconv_nearest_fraction_error" USING x (FLOAT-LONG, BY VALUE), denominator (BY VALUE), out (FLOAT-LONG), detail RETURNING status`

Inputs: `x` is a finite double. The denominator is 1 or more.

Result: `status`. The error is in `out`. A bad input gives a status that is not 0.

### `rm_numconv_parse_fraction`

Reads a fraction such as `37/16` or a mixed number such as `2 5/16`.

`CALL "rm_numconv_parse_fraction" USING input, length (BY VALUE), num, den, detail RETURNING status`

Inputs: `input` is the text. The denominator must not be 0.

Result: `status`. The fraction is in `num` and `den`. A bad input gives a status that is not 0.

### `rm_numconv_is_terminating_decimal`

Tells if a fraction with this denominator has a finite decimal form.

`CALL "rm_numconv_is_terminating_decimal" USING den (two parts, BY VALUE), out (BINARY-CHAR UNSIGNED), detail RETURNING status`

Inputs: `den` is an unsigned 128-bit whole number.

Result: `status`. `out` is 1 for yes and 0 for no. A bad input gives a status that is not 0.

### `rm_numconv_decimal_digits_needed`

Counts the decimal places that a fraction with this denominator needs.

`CALL "rm_numconv_decimal_digits_needed" USING den (two parts, BY VALUE), out (BINARY-LONG UNSIGNED), detail RETURNING status`

Inputs: `den` is an unsigned 128-bit whole number.

Result: `status`. The count is in `out`. A bad input gives a status that is not 0.

### `rm_numconv_fraction_to_decimal_text`

Writes a fraction as decimal text with a number of places.

`CALL "rm_numconv_fraction_to_decimal_text" USING num (two parts, BY VALUE), den (two parts, BY VALUE), digits (BY VALUE), rounding (BY VALUE), out, size, needed, exact (BINARY-CHAR UNSIGNED), detail RETURNING status`

Inputs: `rounding` is `RM-ROUND-HALF-EVEN` (0), `RM-ROUND-HALF-UP` (1) or `RM-ROUND-TOWARD-ZERO` (2).

Result: `status`. The text is in `out` and its length is in `needed`. `exact` is 1 when no digit was cut. A bad input gives a status that is not 0.

### `rm_numconv_write_feet_inches`

Writes inches as feet, inches and a fraction such as `5' 3 7/16"`.

`CALL "rm_numconv_write_feet_inches" USING total_inches (FLOAT-LONG, BY VALUE), denominator (BY VALUE), out, size, needed, detail RETURNING status`

Inputs: `total_inches` is a finite double. The denominator is 1 or more.

Result: `status`. The text is in `out` and its length is in `needed`. A bad input gives a status that is not 0.

## Release notes

Version 0.1.0 adds the 12 whole-number functions and the 14 fraction functions of the C header.
It keeps the 128-bit signed range and reports errors with a status.
English only. No currency.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/cobol)

Copyright (c) 2026 Kevin J. Rice. MIT or Apache-2.0.

<!-- user-page -->
