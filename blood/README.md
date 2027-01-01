# ricemath-numconv for Blood

**Languages:** [Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

Blood itself is pre-alpha, changes often and is not for production use.
This package is tested with Blood 0.0.25 only.

Turn whole numbers and fractions into text and read them back.
Write Roman numerals, English names, digits in different bases, and fractions.
The package is written in Blood. It calls no C or Rust library.

## Install

Blood has no package registry. Add this Git repository from your application folder.
Choose a full commit that contains the Blood package. Replace `FULL_COMMIT` below
with its full 40-character commit. This placeholder is not a release tag.

```sh
blood pkg add https://github.com/ricemath/ricemath-numconv.git --rev=FULL_COMMIT --path=blood/numconv
```

`blood pkg add` also accepts a Git tag with `--tag` instead of `--rev`.
Use a tag only after you check that it exists and contains the package.
`package.lock` pins the contents. See `blood pkg add --help` and `blood guide packages`.
The dependency name is `ricemath_numconv`.

## Example

Put this complete program in `main.blood` of your application.
Use the package name `example`, the entry `example.main` and `caps: [.Stdio]`.
Add the dependency with the install command above.
The [example package](example/package.blood) shows the complete manifest
for use in this workspace.

<!-- example-code -->
```blood
namespace example

pub fn main() -> u8 fails { std.sys.IoError } {
    provide { std.sys.Host } {
        let result = try {
            let roman = ""
            ricemath_numconv.write_roman(1994, mut roman)?
            let number = ricemath_numconv.parse_roman(roman)?
            let value = ricemath_numconv.parse_cardinal("minus one hundred twenty-one")?
            let buffer = Vec.filled<u8>(64, 0)
            let words = ricemath_numconv.write_cardinal(value, mut buffer)?
            "$roman\n$number\n$words\n"
        }
        match result {
            .Ok(text) => {
                std.sys.Stdio.write_out(std.bytes.of_str(text))?
                0
            },
            .Err(error) => {
                std.sys.Stdio.write_out(std.bytes.of_str("$error\n"))?
                1
            },
        }
    }
}
```

Output:

<!-- example-output -->
```text
MCMXCIV
1994
minus one hundred twenty-one
```

From the repository root, build and run the workspace example:

```sh
(cd blood && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood build example.main -o ../target/blood-example)
(ulimit -v 8388608 && nice -n 10 target/blood-example)
```

## Errors

A call with `fails { ricemath_numconv.Error }` uses `?` to pass its error to
the enclosing `try` block. Match `.Ok(value)` or `.Err(error)` as in the example.
Print `$error` to read the argument and rule.
For example, `parse_roman("IIII")` fails with `InvalidInput` for `text`.
`InvalidInput { name, reason }` names the input rule.
`Length { name, expected, found }` means a byte buffer is too short.
`Overflow { function }` means the result does not fit.
`Write` means a caller's text writer failed.

## Inputs and results

Whole numbers, bases, fractions and rounding errors have no units.
`write_feet_inches` takes inches and writes feet and inches.
`Wide` is a private pair of `u64` words, `hi` and `lo`.
Get a signed value from `parse_radix(text, 10)` or `parse_cardinal(text)`;
get an unsigned denominator from `decimal_text_to_fraction` or `parse_fraction`.
Keep the inferred values and pass them to the writers. Do not name the private type.
Signed inputs use two's complement; unsigned inputs use both words without a sign.
The same bits represent different values in signed and unsigned arguments.
For an ordinal, supply only a nonnegative value or an unsigned fraction denominator.
`mut out: [u8]` is a caller-owned byte buffer, such as `Vec.filled<u8>(64, 0)`.
Writers return the text slice in that buffer. The Roman writer takes a text writer
and returns no value; a mutable `str` is a text writer.

Not in this language: `best_fraction_ratio`: needs the shared number types as a Blood package; `float_to_fraction_exact_ratio`: needs the shared number types as a Blood package; `nearest_fraction_error_ratio`: needs the shared number types as a Blood package; `nearest_fraction_error_u`: (uncertainty-only forms are excluded from this port.); `nearest_fraction_of_ratio`: needs the shared number types as a Blood package; forms ending in `_ratio`, `_i64`, `_u` and `_propagate`: need the shared number types as a Blood package.

The forms ending in `_ratio`, `_i64`, `_u` and `_propagate` need the shared
number types as a Blood package. They are not supplied here.
For the recorded compiler limits and workarounds, see [COMPILER-BUGS.md](COMPILER-BUGS.md).

## Functions

Calls below use the prefix `ricemath_numconv.`. Types shown as `Wide` are inferred.

### `write_roman`

**Call:** `write_roman<W: Write>(value: u16, mut out: W) fails { Error }`

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Inputs:** `value` (`u16`, a whole number from 1 to 3999) and `out` (any text writer that the caller gives).

**Result:** Nothing is returned. The numeral is written to `out`, for example `MCMXCIV` for 1994.

**It fails when:** `value` is 0 or above 3999 (invalid input, name `value`). Also when `out` reports a write error.

### `parse_roman`

**Call:** `parse_roman(text: str) -> u16 fails { Error }`

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Inputs:** `text` (a string, upper case letters, standard form from I to MMMCMXCIX).

**Result:** The value as a `u16`, from 1 to 3999.

**It fails when:** `text` is not the standard form of a number from 1 to 3999 (invalid input, name `text`). Empty text, lower case letters and extra characters also fail.

### `write_cardinal`

**Call:** `write_cardinal(value: Wide, mut out: [u8]) -> str fails { Error }`

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Inputs:** `value` (signed `Wide`, any value) and `out` (a byte buffer for the text).

**Result:** The written text, as a slice of `out`. Bytes after the text do not change.

**It fails when:** `out` is too short (length error, name `out`, with the length that is needed). The buffer stays unchanged on this error. All values are valid.

### `write_ordinal`

**Call:** `write_ordinal(value: Wide, mut out: [u8]) -> str fails { Error }`

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Inputs:** `value` (unsigned `Wide`, any value) and `out` (a byte buffer).

**Result:** The written text, as a slice of `out`. Bytes after the text do not change.

**It fails when:** `out` is too short (length error, name `out`, with the length that is needed). The buffer stays unchanged. All values are valid.

### `write_ordinal_number`

**Call:** `write_ordinal_number(value: Wide, mut out: [u8]) -> str fails { Error }`

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Inputs:** `value` (unsigned `Wide`, any value) and `out` (a byte buffer).

**Result:** The written text, as a slice of `out`. Bytes after the text do not change.

**It fails when:** `out` is too short (length error, name `out`, with the length that is needed). The buffer stays unchanged.

### `parse_cardinal`

**Call:** `parse_cardinal(text: str) -> Wide fails { Error }`

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Inputs:** `text` (a string in the exact form of `write_cardinal`: lower case, single spaces, hyphens in tens such as "twenty-one", short scale names up to "undecillion", an optional "minus " prefix).

**Result:** The value as an signed `Wide`.

**It fails when:** the text is not in the standard form (invalid input, name `text`, with the rule that failed). For example "and", extra zero groups, "minus zero" and wrong order of scale names fail. Also when the value does not fit in signed `Wide` (overflow, function `parse_cardinal`).

### `write_radix`

**Call:** `write_radix(value: Wide, base: u32, mut out: [u8]) -> str fails { Error }`

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Inputs:** `value` (signed `Wide`, any value), `base` (`u32`, from 2 to 36) and `out` (a byte buffer). A buffer of 129 bytes is always enough.

**Result:** The text, as a slice of `out`. A negative value has a leading `-`. Zero is `0`.

**It fails when:** `base` is outside 2 to 36 (invalid input, name `base`). Also when `out` is too short (length error, name `out`). Each error leaves `out` unchanged.

### `parse_radix`

**Call:** `parse_radix(text: str, base: u32) -> Wide fails { Error }`

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Inputs:** `text` (a string with an optional leading `-` and then digits that the base permits; leading zeroes are fine) and `base` (`u32`, from 2 to 36).

**Result:** The value as an signed `Wide`.

**It fails when:** `base` is outside 2 to 36, or `text` has no digits, a `+`, spaces, separators or a digit that is too big for the base (invalid input, name `base` or `text`). Also when the value does not fit in signed `Wide` (overflow, function `parse_radix`).

### `write_negative_radix`

**Call:** `write_negative_radix(value: Wide, base: u32, mut out: [u8]) -> str fails { Error }`

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Inputs:** `value` (signed `Wide`, any value), `base` (`u32`, from 2 to 36; the real base is −`base`) and `out` (a byte buffer). A buffer of 129 bytes is always enough.

**Result:** The text, as a slice of `out`. It has no sign and no leading zeroes, except `0` for zero.

**It fails when:** `base` is outside 2 to 36 (invalid input, name `base`). Also when `out` is too short (length error, name `out`). Each error leaves `out` unchanged.

### `parse_negative_radix`

**Call:** `parse_negative_radix(text: str, base: u32) -> Wide fails { Error }`

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Inputs:** `text` (a string of digits that the base permits, upper or lower case, leading zeroes fine; no sign, no spaces, not empty) and `base` (`u32`, from 2 to 36; the real base is −`base`).

**Result:** The value as an signed `Wide`.

**It fails when:** `base` is outside 2 to 36, or `text` is empty or has a bad character (invalid input, name `base` or `text`). Also when the value does not fit in signed `Wide` (overflow, function `parse_negative_radix`).

### `write_balanced_ternary`

**Call:** `write_balanced_ternary(value: Wide, mut out: [u8]) -> str fails { Error }`

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Inputs:** `value` (signed `Wide`, any value) and `out` (a byte buffer). A buffer of 129 bytes is always enough.

**Result:** The text, as a slice of `out`, with the characters `-` (worth −1), `0` and `+` (worth +1). It has no leading zeroes, except `0` for zero, and no sign prefix.

**It fails when:** `out` is too short (length error, name `out`). The buffer stays unchanged.

### `parse_balanced_ternary`

**Call:** `parse_balanced_ternary(text: str) -> Wide fails { Error }`

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Inputs:** `text` (a string of the characters `-`, `0` and `+`; leading zeroes are fine; not empty).

**Result:** The value as an signed `Wide`.

**It fails when:** `text` is empty or has any other character (invalid input, name `text`). Also when the value does not fit in signed `Wide` (overflow, function `parse_balanced_ternary`).

### `decimal_text_to_fraction`

**Call:** `decimal_text_to_fraction(text: str) -> (Wide, Wide) fails { Error }`

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Inputs:** `text` (optional sign, digits with an optional point, optional exponent).

**Result:** `(Wide, Wide)`: numerator and denominator in lowest terms.

**It fails when:** `text` is not a decimal number (invalid input, name `text`), or the reduced value does not fit (overflow).

### `float_to_fraction_exact`

**Call:** `float_to_fraction_exact(x: f64) -> (Wide, Wide) fails { Error }`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Inputs:** `x` (`f64`, finite).

**Result:** `(Wide, Wide)` in lowest terms; the denominator is a power of two.

**It fails when:** `x` is NaN or infinite (invalid input, name `x`), or the value does not fit (overflow).

### `best_fraction`

**Call:** `best_fraction(x: f64, max_denominator: u64) -> (Wide, Wide) fails { Error }`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Inputs:** `x` (`f64`, finite) and `max_denominator` (`u64`, at least 1).

**Result:** `(Wide, Wide)` in lowest terms. On an exact tie the smaller denominator wins.

**It fails when:** `x` is not finite, `max_denominator` is 0, or the exact value of `x` does not fit (overflow).

### `best_fraction_exact`

**Call:** `best_fraction_exact(num: Wide, den: Wide, max_denominator: u64) -> (Wide, Wide) fails { Error }`

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Inputs:** `num` (signed `Wide`), `den` (unsigned `Wide`, at least 1) and `max_denominator` (`u64`, at least 1).

**Result:** `(Wide, Wide)` in lowest terms.

**It fails when:** `den` is 0 or `max_denominator` is 0 (invalid input), or a result does not fit (overflow).

### `best_fraction_text`

**Call:** `best_fraction_text(text: str, max_denominator: u64) -> (Wide, Wide) fails { Error }`

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Inputs:** `text` (a decimal text) and `max_denominator` (`u64`, at least 1).

**Result:** `(Wide, Wide)` in lowest terms.

**It fails when:** The errors of decimal_text_to_fraction and best_fraction_exact.

### `nearest_fraction_of`

**Call:** `nearest_fraction_of(x: f64, denominator: u64) -> (Wide, Wide, Wide) fails { Error }`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Inputs:** `x` (`f64`, finite) and `denominator` (`u64`, at least 1).

**Result:** `(whole, num, den)` as `(Wide, Wide, Wide)`, in lowest terms. `whole` is the integer part toward zero, `num` has the sign of the value, and a tie goes to the even numerator before the reduction.

**It fails when:** `x` is not finite or `denominator` is 0 (invalid input), or the result does not fit (overflow).

### `nearest_fraction_error`

**Call:** `nearest_fraction_error(x: f64, denominator: u64) -> f64 fails { Error }`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Inputs:** The same as nearest_fraction_of.

**Result:** An `f64`. It is the nearest `f64` to the exact error, so small errors keep their digits.

**It fails when:** The same as nearest_fraction_of.

### `write_mixed`

**Call:** `write_mixed(num: Wide, den: Wide, mut out: [u8]) -> str fails { Error }`

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Inputs:** `num` (signed `Wide`), `den` (unsigned `Wide`, at least 1) and `out` (a byte buffer).

**Result:** The text, borrowed from `out`. The fraction is reduced first.

**It fails when:** `den` is 0 (invalid input), or `out` is too short (length; `out` stays unchanged).

### `write_fraction`

**Call:** `write_fraction(num: Wide, den: Wide, mut out: [u8]) -> str fails { Error }`

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Inputs:** `num` (signed `Wide`), `den` (unsigned `Wide`, at least 1) and `out`.

**Result:** The text, borrowed from `out`. A whole number is written as `3/1`.

**It fails when:** `den` is 0 (invalid input), or `out` is too short (length).

### `parse_fraction`

**Call:** `parse_fraction(text: str) -> (Wide, Wide) fails { Error }`

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Inputs:** `text`. The sign is the first character and applies to the whole value.

**Result:** `(Wide, Wide)` in lowest terms.

**It fails when:** The denominator is 0 or the text is something else (invalid input, name `den` or `text`), or the value does not fit (overflow).

### `is_terminating_decimal`

**Call:** `is_terminating_decimal(den: Wide) -> bool`

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Inputs:** `den` (unsigned `Wide`; pass the reduced denominator).

**Result:** A `bool`. Zero gives `false`.

**It fails when:** It never fails.

### `decimal_digits_needed`

**Call:** `decimal_digits_needed(den: Wide) -> u32 fails { Error }`

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Inputs:** `den` (unsigned `Wide`, reduced).

**Result:** A `u32`.

**It fails when:** `den` is 0 or has another prime factor (invalid input, name `den`).

### `fraction_to_decimal_text`

**Call:** `fraction_to_decimal_text( num: Wide, den: Wide, digits: u32, rounding: Rounding, mut out: [u8], ) -> (str, bool) fails { Error }`

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Inputs:** `num`, `den`, `digits` (`u32`, at most 100), `rounding` (`HalfEven`, `HalfUp` away from zero, or `TowardZero`) and `out`.

**Result:** The text and `exact` (true when no digit was lost). A result that rounds to zero has no sign.

**It fails when:** `den` is 0 or `digits` is above 100 (invalid input), `den` is above `u128::MAX / 10` in a step (overflow), or `out` is too short.

### `write_feet_inches`

**Call:** `write_feet_inches(total_inches: f64, denominator: u64, mut out: [u8]) -> str fails { Error }`

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Inputs:** `total_inches` (`f64`, finite), `denominator` (`u64`, at least 1) and `out`.

**Result:** The text. Rounding is done on the total, so 11 16/16 inches carries into the next foot. A length under one foot has no feet part.

**It fails when:** The errors of nearest_fraction_of, or `out` is too short.

### `best_fraction_f32`

**Call:** `best_fraction_f32(x: f32, max_denominator: u64) -> (Wide, Wide) fails { Error }`

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Inputs:** `x` (`f32`, finite) and `max_denominator` (`u64`, at least 1).

**Result:** `(Wide, Wide)` in lowest terms. On an exact tie the smaller denominator wins.

**It fails when:** `x` is not finite, `max_denominator` is 0, or the exact value of `x` does not fit (overflow).

### `float_to_fraction_exact_f32`

**Call:** `float_to_fraction_exact_f32(x: f32) -> (Wide, Wide) fails { Error }`

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Inputs:** `x` (`f32`, finite).

**Result:** `(Wide, Wide)` in lowest terms; the denominator is a power of two.

**It fails when:** `x` is NaN or infinite (invalid input, name `x`), or the value does not fit (overflow).

### `nearest_fraction_error_f32`

**Call:** `nearest_fraction_error_f32(x: f32, denominator: u64) -> f32 fails { Error }`

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Inputs:** `x` (`f32`, finite) and `denominator` (`u64`, at least 1).

**Result:** An `f32`. It is the nearest `f32` to the exact error, so small errors keep their digits.

**It fails when:** The same as nearest_fraction_of.

### `nearest_fraction_of_f32`

**Call:** `nearest_fraction_of_f32(x: f32, denominator: u64) -> (Wide, Wide, Wide) fails { Error }`

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Inputs:** `x` (`f32`, finite) and `denominator` (`u64`, at least 1).

**Result:** `(whole, num, den)` as `(Wide, Wide, Wide)`, in lowest terms. `whole` is the integer part toward zero, `num` has the sign of the value, and a tie goes to the even numerator before the reduction.

**It fails when:** `x` is not finite or `denominator` is 0 (invalid input), or the result does not fit (overflow).

## Release notes

- 0.1.0: native Blood conversions, fraction functions and `f32` forms.
  The user example is built and its output is checked against this page.

[Source folder](https://github.com/ricemath/ricemath-numconv/tree/main/blood).

---

[justanyone.com](https://justanyone.com) | [MIT](../LICENSE-MIT) OR [Apache-2.0](../LICENSE-APACHE)

<!-- user-page -->
