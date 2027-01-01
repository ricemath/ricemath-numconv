# C API

**Languages:** [Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

Build the C library with Rust 1.85 or later:

```sh
cargo build --offline --release -p ricemath-numconv-capi
cc -std=c99 -I capi/include capi/examples/roman.c \
  target/release/libricemath_numconv_capi.a -ldl -lpthread -lm -o target/capi-example
./target/capi-example
```

These link flags apply to Linux. Use the system libraries for your target on other systems.
The build also makes a shared library and a Rust rlib.
For shared linking, use `-L target/release -lricemath_numconv_capi`.
Set the system library search path to the directory that contains the shared library.
Nothing is published.

The header is `capi/include/ricemath_numconv.h`.
Run `python3 -I tools/gen_capi.py` to generate it from the Rust exports.

## Types and storage

All functions return `int32_t`. The status is zero on success.
`RmI128` has `int64_t high` and `uint64_t low`.
Its value is `high * 2^64 + low`. This is two's complement, without signed overflow in C.
For example, `{ -1, UINT64_MAX }` means minus one.
`RmU128` has two `uint64_t` fields, `high` and `low`.
Its value is `high * 2^64 + low` without a sign.
These halves describe the value, independent of byte order.
The generic Roman writer uses `uint16_t` for the number and a caller byte buffer for the Rust writer.
Fraction functions have the number forms described below.

Text inputs are `const uint8_t *input` and `size_t length`.
Length is a byte count. Text must be valid UTF-8. No NUL terminator is required or read.
An embedded NUL is an input byte and is rejected by the parsers.
A null input is rejected even with zero length. Use a valid pointer for empty text.
Input length must be at most `PTRDIFF_MAX`.

Writers take `uint8_t *out`, `size_t size`, and `size_t *needed`.
Size is buffer capacity in bytes. On success, needed is the number of bytes written.
There is no NUL terminator. Bytes after the result stay unchanged.
To get the required size, pass null out, zero size, and a valid needed pointer.
This query succeeds without writing text. A nonnull buffer with zero size is a short buffer.
For a short buffer, the detail contains the required size and needed stays unchanged.

Parser out points to one integer object of the type in the table below.
All nonnull pointers must be aligned and valid for the stated reads or writes.
Writable regions must be disjoint from each other and from inputs.
Pointers must remain valid for the whole call. Concurrent calls must use separate writable storage.
The caller must not modify input bytes during a call.
The library can detect null pointers. It cannot validate other pointer addresses or capacity claims.

The library has no allocation and no thread-local or shared mutable state.
Writers first use a stack buffer, then copy only after all checks pass.
The word buffer has 1024 bytes. An integer has at most 13 three-digit groups.
Each group and scale name takes fewer than 64 bytes, so this buffer covers every supported integer.
No panic can pass through the C boundary. Callers must obey the pointer rules.

## Number types

The plain real-number functions take `double`.
The shared list is `docs/number-forms.tsv`. A `-` means that the form does not exist.
Run `python3 -I tools/gen_capi_number_forms.py` after a list change.
Then run `python3 -I tools/gen_capi.py` to write the header. The gate checks both.
The header gives the full declarations. New forms keep the status and optional detail rules.
All writable outputs stay unchanged on error.

The `_f32` form takes `float`. A real result is also `float`.
It computes with the exact widened input, then rounds a real result once.
Fraction and mixed-number outputs keep the plain integer fields.
For example, `rm_numconv_float_to_fraction_exact_f32(0.5f, &num, &den, NULL)`
returns status 0 and the fraction 1/2 in `RmI128 num` and `RmU128 den`.
A value above the float range becomes infinity on conversion to float. These functions reject it.

The `_ratio` form takes `rm_ratio`, defined as
`struct rm_ratio { int64_t num; int64_t den; }`.
The denominator can be negative on input. It must not be zero.
The output is a reduced `rm_ratio` with a positive denominator.
For example, with `rm_ratio x = {3, 8}` and `rm_ratio out`,
`rm_numconv_best_fraction_ratio(x, 10, &out, NULL)` returns status 0 and `{3, 8}`.
These forms are marked `rounded` in the list. A fractional input rounds once to double.
An integral input must be exact in double, including a ratio that reduces to an integer.
The nearest mixed-number form returns the whole value as one ratio.
For example, `rm_numconv_nearest_fraction_of_ratio((rm_ratio){23, 10}, 16, &out, NULL)`
returns status 0 and `{37, 16}`.
A real error result becomes the exact fraction of its double bits.
The call fails with overflow status 3 if either reduced output field does not fit `int64_t`.
No result is silently rounded to fit a ratio.

The `_i64` form takes `int64_t` for each real input and returns the same type as `_ratio`.
For example, `rm_numconv_best_fraction_i64(3, 10, &out, NULL)` returns status 0 and `{3, 1}`.
This form is necessary because C converts an `int64_t` to double without a message,
even above 2^53. Passing `INT64_C(9007199254740993)` returns invalid status 1.
Passing that integer through a ratio also returns invalid status 1.
An `int32_t` passes to `_i64` with no loss.
For an integral test of a fractional list example, the tests use its numerator.

`write_feet_inches` has no added forms. Its output-buffer entry has no complete
example in the shared list, so each added form is `-` there.
The text, Roman, word, radix and integer-only fraction functions have no added forms.
Their entries have no real-number input or result.
There are no list or array real inputs among the enabled C forms.

## Functions

Each name below has the prefix `rm_numconv_`.
Every writer has the `out`, `size`, `needed` arguments above.
Every function has a final optional `RmDetail *detail` argument.

| Name | Value input or result type | Rule and result |
|---|---|---|
| `write_roman` | `uint16_t` input | Write a value from 1 to 3999 as upper-case subtractive Roman text. |
| `parse_roman` | `uint16_t` result | Read the standard upper-case Roman form from I to MMMCMXCIX. |
| `write_cardinal` | `RmI128` input | Write the English short-scale cardinal name. Negative values start with `minus `. No `and` is used. |
| `write_ordinal` | `RmU128` input | Write the English ordinal name. Only the last word changes from the cardinal form. |
| `write_ordinal_number` | `RmU128` input | Write decimal digits with st, nd, rd, or th. Values ending in 11, 12, or 13 use th. |
| `parse_cardinal` | `RmI128` result | Read exactly the form of the cardinal writer. Reject noncanonical text and values outside the signed 128-bit range. |
| `write_radix` | `RmI128` input | Write base 2 through 36, with digits 0-9 and a-z. Negative values have a leading minus. |
| `parse_radix` | `RmI128` result | Read base 2 through 36. Accept either letter case and leading zeroes. Accept a leading minus, but no plus. |
| `write_negative_radix` | `RmI128` input | Write in base minus base. Base is its positive magnitude, 2 through 36. No sign prefix is used. |
| `parse_negative_radix` | `RmI128` result | Read signless negative-base digits. Accept either letter case and leading zeroes. |
| `write_balanced_ternary` | `RmI128` input | Write digits minus, 0, plus, with values -1, 0, 1. No sign prefix is used. |
| `parse_balanced_ternary` | `RmI128` result | Read only minus, 0, plus. Leading zeroes are accepted. |
| `decimal_text_to_fraction` | `RmI128`, `RmU128` result | Read decimal text as an exact reduced fraction. |
| `float_to_fraction_exact` | `double` input | Give the exact reduced fraction of a finite double. |
| `best_fraction` | `double`, `uint64_t` input | Nearest fraction to a double with denominator up to `max_denominator`. |
| `best_fraction_exact` | `RmI128`, `RmU128`, `uint64_t` input | Nearest fraction to `in_num/in_den` with denominator up to `max_denominator`. |
| `best_fraction_text` | text, `uint64_t` input | Nearest fraction to a decimal text with denominator up to `max_denominator`. |
| `nearest_fraction_of` | `double`, `uint64_t` input | Mixed number `(whole, num, den)` rounded to `1/denominator`. |
| `nearest_fraction_error` | `double` result | Signed error `x - result` of `nearest_fraction_of`. |
| `write_mixed` | `RmI128`, `RmU128` input | Write reduced mixed number text such as `2 5/16`. |
| `write_fraction` | `RmI128`, `RmU128` input | Write reduced fraction text such as `37/16`. |
| `parse_fraction` | `RmI128`, `RmU128` result | Read fraction, mixed number, integer, or Unicode vulgar fraction. |
| `is_terminating_decimal` | `uint8_t` result | Set `*out` to 1 when `1/den` ends in base 10, else 0. |
| `decimal_digits_needed` | `uint32_t` result | Decimal places required for a terminating denominator. |
| `fraction_to_decimal_text` | text and `uint8_t` exact flag | Write fraction with 0 to 100 decimal places and rounding code 0, 1, or 2. |
| `write_feet_inches` | `double`, `uint64_t` input | Write inches as feet and inches with nearest fraction. |

The integer values have no physical unit. Lengths in `rm_numconv_write_feet_inches` are in inches. All text lengths and capacities are byte counts.
Every writer writes zero as a nonempty result, except the Roman writer, which rejects zero.
Every parser rejects empty text. Radix parsers reject invalid digits and signed overflow.

### `rm_numconv_write_roman`

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Call:** `int32_t rm_numconv_write_roman(uint16_t value, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `value` (`uint16_t`, no unit, 1 to 3999), `out` (`uint8_t *`, byte buffer or NULL for size query), `size` (`size_t`, bytes), `needed` (`size_t *`, non-null), `detail` (`RmDetail *`, optional).

**Result:** Returns `RM_NUMCONV_OK` (0); writes bytes to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_INVALID` (`value` outside 1 to 3999), `RM_NUMCONV_LENGTH` (`out` too short), `RM_NUMCONV_NULL` (`needed` is null).

### `rm_numconv_parse_roman`

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Call:** `int32_t rm_numconv_parse_roman(const uint8_t *input, size_t length, uint16_t *out, RmDetail *detail);`

**Inputs:** `input` (`const uint8_t *`, UTF-8 bytes, non-null), `length` (`size_t`, bytes, at most `PTRDIFF_MAX`), `out` (`uint16_t *`, non-null), `detail` (`RmDetail *`, optional).

**Result:** Returns `RM_NUMCONV_OK` (0); writes 1 to 3999 to `*out`.

**Errors:** `RM_NUMCONV_INVALID` (not standard Roman form), `RM_NUMCONV_LENGTH` (`length` too large), `RM_NUMCONV_NULL` (`input` or `out` is null).

### `rm_numconv_write_cardinal`

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Call:** `int32_t rm_numconv_write_cardinal(RmI128 value, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `value` (`RmI128`, no unit, any signed 128-bit value), `out`, `size`, `needed`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes UTF-8 words to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_LENGTH` (`out` too short), `RM_NUMCONV_NULL` (`needed` is null).

### `rm_numconv_write_ordinal`

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Call:** `int32_t rm_numconv_write_ordinal(RmU128 value, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `value` (`RmU128`, no unit, any unsigned 128-bit value), `out`, `size`, `needed`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes UTF-8 ordinal words to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_LENGTH` (`out` too short), `RM_NUMCONV_NULL` (`needed` is null).

### `rm_numconv_write_ordinal_number`

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Call:** `int32_t rm_numconv_write_ordinal_number(RmU128 value, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `value` (`RmU128`, no unit, any unsigned 128-bit value), `out`, `size`, `needed`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes digits and suffix to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_LENGTH` (`out` too short), `RM_NUMCONV_NULL` (`needed` is null).

### `rm_numconv_parse_cardinal`

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Call:** `int32_t rm_numconv_parse_cardinal(const uint8_t *input, size_t length, RmI128 *out, RmDetail *detail);`

**Inputs:** `input` (`const uint8_t *`, UTF-8 bytes, non-null), `length` (`size_t`, bytes), `out` (`RmI128 *`, non-null), `detail` (`RmDetail *`, optional).

**Result:** Returns `RM_NUMCONV_OK` (0); writes the signed 128-bit value to `*out`.

**Errors:** `RM_NUMCONV_INVALID` (non-standard text), `RM_NUMCONV_OVERFLOW` (does not fit in `RmI128`), `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_write_radix`

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Call:** `int32_t rm_numconv_write_radix(RmI128 value, uint32_t base, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `value` (`RmI128`, no unit), `base` (`uint32_t`, no unit, 2 to 36), `out`, `size`, `needed`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes lower-case digits to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_INVALID` (`base` outside 2 to 36), `RM_NUMCONV_LENGTH` (`out` too short), `RM_NUMCONV_NULL`.

### `rm_numconv_parse_radix`

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Call:** `int32_t rm_numconv_parse_radix(const uint8_t *input, size_t length, uint32_t base, RmI128 *out, RmDetail *detail);`

**Inputs:** `input`, `length`, `base` (`uint32_t`, no unit, 2 to 36), `out` (`RmI128 *`), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes the value to `*out`.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_write_negative_radix`

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Call:** `int32_t rm_numconv_write_negative_radix(RmI128 value, uint32_t base, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `value` (`RmI128`, no unit), `base` (`uint32_t`, no unit, magnitude 2 to 36 for base `-base`), `out`, `size`, `needed`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes signless digits to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_parse_negative_radix`

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Call:** `int32_t rm_numconv_parse_negative_radix(const uint8_t *input, size_t length, uint32_t base, RmI128 *out, RmDetail *detail);`

**Inputs:** `input`, `length`, `base` (`uint32_t`, no unit, magnitude 2 to 36 for base `-base`), `out` (`RmI128 *`), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes the value to `*out`.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_write_balanced_ternary`

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Call:** `int32_t rm_numconv_write_balanced_ternary(RmI128 value, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `value` (`RmI128`, no unit), `out`, `size`, `needed`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes `-`, `0`, `+` digits to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_parse_balanced_ternary`

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Call:** `int32_t rm_numconv_parse_balanced_ternary(const uint8_t *input, size_t length, RmI128 *out, RmDetail *detail);`

**Inputs:** `input`, `length`, `out` (`RmI128 *`), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes the value to `*out`.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_decimal_text_to_fraction`

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Call:** `int32_t rm_numconv_decimal_text_to_fraction(const uint8_t *input, size_t length, RmI128 *num, RmU128 *den, RmDetail *detail);`

**Inputs:** `input` (`const uint8_t *`, UTF-8 bytes), `length` (`size_t`, bytes), `num` (`RmI128 *`, non-null), `den` (`RmU128 *`, non-null), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes reduced numerator and denominator to `*num` and `*den`.

**Errors:** `RM_NUMCONV_INVALID` (not a decimal number), `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_float_to_fraction_exact`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Call:** `int32_t rm_numconv_float_to_fraction_exact(double x, RmI128 *num, RmU128 *den, RmDetail *detail);`

**Inputs:** `x` (`double`, no unit, finite), `num` (`RmI128 *`), `den` (`RmU128 *`), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes reduced numerator and denominator to `*num` and `*den`.

**Errors:** `RM_NUMCONV_INVALID` (`x` is NaN or infinite), `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_NULL`.

### `rm_numconv_best_fraction`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Call:** `int32_t rm_numconv_best_fraction(double x, uint64_t max_denominator, RmI128 *num, RmU128 *den, RmDetail *detail);`

**Inputs:** `x` (`double`, no unit, finite), `max_denominator` (`uint64_t`, no unit, at least 1), `num`, `den`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes reduced numerator and denominator to `*num` and `*den`.

**Errors:** `RM_NUMCONV_INVALID` (`x` not finite or `max_denominator` is 0), `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_NULL`.

### `rm_numconv_best_fraction_exact`

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Call:** `int32_t rm_numconv_best_fraction_exact(RmI128 in_num, RmU128 in_den, uint64_t max_denominator, RmI128 *num, RmU128 *den, RmDetail *detail);`

**Inputs:** `in_num` (`RmI128`, no unit), `in_den` (`RmU128`, no unit, at least 1), `max_denominator` (`uint64_t`, no unit, at least 1), `num`, `den`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes reduced numerator and denominator to `*num` and `*den`.

**Errors:** `RM_NUMCONV_INVALID` (`in_den` or `max_denominator` is 0), `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_NULL`.

### `rm_numconv_best_fraction_text`

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Call:** `int32_t rm_numconv_best_fraction_text(const uint8_t *input, size_t length, uint64_t max_denominator, RmI128 *num, RmU128 *den, RmDetail *detail);`

**Inputs:** `input`, `length`, `max_denominator` (`uint64_t`, no unit, at least 1), `num`, `den`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes reduced numerator and denominator to `*num` and `*den`.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_nearest_fraction_of`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Call:** `int32_t rm_numconv_nearest_fraction_of(double x, uint64_t denominator, RmI128 *whole, RmI128 *num, RmU128 *den, RmDetail *detail);`

**Inputs:** `x` (`double`, no unit, finite), `denominator` (`uint64_t`, no unit, at least 1), `whole` (`RmI128 *`), `num` (`RmI128 *`), `den` (`RmU128 *`), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes whole part, signed numerator, and denominator.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_NULL`.

### `rm_numconv_nearest_fraction_error`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Call:** `int32_t rm_numconv_nearest_fraction_error(double x, uint64_t denominator, double *out, RmDetail *detail);`

**Inputs:** `x` (`double`, no unit, finite), `denominator` (`uint64_t`, no unit, at least 1), `out` (`double *`, non-null), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes the signed rounding error to `*out`.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_NULL`.

### `rm_numconv_write_mixed`

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Call:** `int32_t rm_numconv_write_mixed(RmI128 num, RmU128 den, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `num` (`RmI128`, no unit), `den` (`RmU128`, no unit, at least 1), `out`, `size`, `needed`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes reduced mixed number text to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_INVALID` (`den` is 0), `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_write_fraction`

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Call:** `int32_t rm_numconv_write_fraction(RmI128 num, RmU128 den, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `num` (`RmI128`, no unit), `den` (`RmU128`, no unit, at least 1), `out`, `size`, `needed`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes reduced fraction text to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_INVALID` (`den` is 0), `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_parse_fraction`

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Call:** `int32_t rm_numconv_parse_fraction(const uint8_t *input, size_t length, RmI128 *num, RmU128 *den, RmDetail *detail);`

**Inputs:** `input`, `length`, `num` (`RmI128 *`), `den` (`RmU128 *`), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes reduced numerator and denominator to `*num` and `*den`.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_is_terminating_decimal`

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Call:** `int32_t rm_numconv_is_terminating_decimal(RmU128 den, uint8_t *out, RmDetail *detail);`

**Inputs:** `den` (`RmU128`, no unit, reduced denominator), `out` (`uint8_t *`, non-null), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); sets `*out` to `1` if terminating or `0` otherwise.

**Errors:** `RM_NUMCONV_NULL` (`out` is null).

### `rm_numconv_decimal_digits_needed`

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Call:** `int32_t rm_numconv_decimal_digits_needed(RmU128 den, uint32_t *out, RmDetail *detail);`

**Inputs:** `den` (`RmU128`, no unit, reduced denominator), `out` (`uint32_t *`, non-null), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes the number of decimal places to `*out`.

**Errors:** `RM_NUMCONV_INVALID` (`den` is 0 or has a prime factor other than 2 and 5), `RM_NUMCONV_NULL`.

### `rm_numconv_fraction_to_decimal_text`

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Call:** `int32_t rm_numconv_fraction_to_decimal_text(RmI128 num, RmU128 den, uint32_t digits, uint32_t rounding, uint8_t *out, size_t size, size_t *needed, uint8_t *exact, RmDetail *detail);`

**Inputs:** `num` (`RmI128`, no unit), `den` (`RmU128`, no unit, at least 1), `digits` (`uint32_t`, no unit, 0 to 100), `rounding` (`uint32_t`: `0` half-even, `1` half-up, `2` toward-zero), `out`, `size`, `needed`, `exact` (`uint8_t *`, non-null), `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes decimal text to `out`, byte count to `*needed`, and `1` or `0` to `*exact`.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

### `rm_numconv_write_feet_inches`

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Call:** `int32_t rm_numconv_write_feet_inches(double total_inches, uint64_t denominator, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);`

**Inputs:** `total_inches` (`double`, unit: inches, finite), `denominator` (`uint64_t`, no unit, at least 1), `out`, `size`, `needed`, `detail`.

**Result:** Returns `RM_NUMCONV_OK` (0); writes feet and inches text to `out` and byte count to `*needed`.

**Errors:** `RM_NUMCONV_INVALID`, `RM_NUMCONV_OVERFLOW`, `RM_NUMCONV_LENGTH`, `RM_NUMCONV_NULL`.

Fraction example (prints `22/7`):

```c
RmI128 num = {0, 0};
RmU128 den = {0, 0};
uint8_t buf[32] = {0};
size_t needed = 0;
if (rm_numconv_best_fraction(3.141592653589793, 10, &num, &den, NULL) == RM_NUMCONV_OK
    && rm_numconv_write_fraction(num, den, buf, sizeof buf, &needed, NULL) == RM_NUMCONV_OK) {
    fwrite(buf, 1, needed, stdout);
    putchar('\n');
}
```

## Errors

| Status | Header constant | Meaning |
|---|---|---|
| 0 | `RM_NUMCONV_OK` | Success. |
| 1 | `RM_NUMCONV_INVALID` | Input breaks a text, value, or base rule. |
| 2 | `RM_NUMCONV_LENGTH` | Output is too short, or input length exceeds the pointer range. |
| 3 | `RM_NUMCONV_OVERFLOW` | The parsed integer does not fit. |
| 4 | `RM_NUMCONV_NULL` | A required pointer is null. |
| 5 | `RM_NUMCONV_INTERNAL` | A conversion failed internally. |

On an error, out and needed stay unchanged. Only detail can change.
On success, detail stays unchanged. Pass null to omit it.
The detail kind matches the returned status.
Argument and reason are immutable static UTF-8 byte pointers with their byte lengths.
They have no NUL terminator. Do not modify or free them.
They remain valid until the library is unloaded.
For length errors on out, expected is the required byte count and found is size.
Other errors use zero for expected and found.
Overflow uses the Rust function name as the argument. Other errors name the failed argument.
Errors are checked in call order. A function need not report all invalid arguments at once.

## Prebuilt archives

You do not need a Rust toolchain to use the C library. Each tag `v*` or `c-v*` publishes archives on the release page.

Each archive has `include/ricemath_numconv.h`, the shared and static library in `lib/`, and the licences. The release has a `SHA256SUMS.txt` file for all archives.

Platforms:

- Linux x86_64 and aarch64 (`.tar.gz`)
- macOS x86_64 and aarch64 (`.tar.gz`)
- Windows x86_64 (`.zip`, with the import library `ricemath_numconv_capi.dll.lib`)
- Windows aarch64 (`.zip`, with the import library `ricemath_numconv_capi.dll.lib`)

Archives for a platform:

| Archive ends with | Processor | Use |
|---|---|---|
| (nothing) | baseline: any x86-64, or the base ARM | Normal and recommended |
| `-x86-64-v3` | x86-64 with AVX2, BMI2 and FMA (Linux and Windows x86_64) | Only if your processor has the level |
| `-x86-64-v4` | x86-64 with AVX-512 (Linux and Windows x86_64) | Only if your processor has the level |

Each level archive is built with `-C target-feature=-fma`, so that its results are bit for bit equal to the baseline. A level archive is built with the fixed level, never `native`. The release text says when a level archive was built but not run.

To see the level of your processor: on Linux, run `grep -o -w -E 'avx2|bmi2|fma|avx512f' /proc/cpuinfo | sort -u`. On Windows, run `[System.Runtime.Intrinsics.X86.Avx2]::IsSupported` and `[System.Runtime.Intrinsics.X86.Avx512F]::IsSupported` in PowerShell 7. Level v3 needs `avx2`, `bmi2` and `fma`. Level v4 also needs `avx512f`. When in doubt, use the baseline archive.

Steps:

1. Download the archive for your platform and `SHA256SUMS.txt`.
2. Check it: `sha256sum -c SHA256SUMS.txt --ignore-missing`.
3. Unpack it.
4. Compile with `-I <dir>/include`, and link with `-L <dir>/lib -lricemath_numconv_capi` (shared) or with `<dir>/lib/libricemath_numconv_capi.a -lm -ldl -lpthread` (static, Linux).

## Complete example

This is `capi/examples/roman.c`.

```c
#include "ricemath_numconv.h"
#include <stdio.h>

int main(void)
{
    uint8_t out[16] = {0};
    size_t needed = 0;
    if (rm_numconv_write_roman(1994, out, sizeof out, &needed, NULL) != 0) {
        return 1;
    }
    if (fwrite(out, 1, needed, stdout) != needed || putchar('\n') == EOF) {
        return 1;
    }
    return 0;
}
```

Output:

```text
MCMXCIV
```

## Release notes

There is no release yet. Each change is in the [change log](https://github.com/ricemath/ricemath-numconv/blob/main/CHANGELOG.md).

## Technical notes

The gate checks the header and checks that each public Rust function has an export.
For `capi/examples/roman.c`:
The gate checks the source and output.

### Fixture results file

The program `wasm/examples/fixture_results.rs` prints the result of the Rust core for each row of `tests/fixtures/values.tsv`. Run it from the repository root:

```sh
cargo run --offline --locked --quiet -p ricemath-numconv-wasm --example fixture_results
```

The other language rows replay the fixtures and compare their results with this output.

Each `R` line has eight fields, separated by tabs:

1. `R`.
2. The type: `f64`, `f32`, or `text` for a function with text or integers only.
3. The function number: the position of the function name in the sorted list of the function names of the fixture file, from 0.
4. `name:case`. When a row has no case name, the case is the line number of the fixture row.
5. The arguments, separated by commas.
6. The results, separated by commas.
7. The C status number. 0 is success.
8. The name of the detail field that the C function sets, or `-`.

A floating-point number is its bits as 16 (`f64`) or 8 (`f32`) hexadecimal digits. An integer is `i` and its decimal digits. A text is `t` and its UTF-8 bytes as hexadecimal digits. A complex number is two numbers. A slice argument is `n` and its length, then its elements. An empty list is `-`.

The last line is `END` and the number of `R` lines. A fixture row that no public Rust function can run is listed by name, with the reason, in the constant `EXCEPTIONS` of the program. That list is empty now. The program ends with a failure status when a result differs from the fixture value.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
