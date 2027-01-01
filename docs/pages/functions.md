# ricemath-numconv

**Languages:** [Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md) | [Rust](https://github.com/ricemath/ricemath-numconv/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-numconv/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-numconv/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-numconv/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-numconv/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-numconv/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-numconv/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-numconv/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-numconv/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-numconv/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-numconv/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-numconv/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-numconv/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-numconv/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-numconv/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-numconv/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-numconv/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-numconv/blob/main/vb/README.md)

## In plain words

This library turns whole numbers into text and text back into whole numbers. It writes Roman numerals, English number names, and digits in many bases.

**What you can do with it:**

- Write a year as a Roman numeral, and read one back: [write_roman](#write_roman), [parse_roman](#parse_roman).
- Spell a number in English, for example for a cheque or a report: [write_cardinal](#write_cardinal).
- Spell a position in English ("twenty-first"): [write_ordinal](#write_ordinal).
- Write a position in short form ("21st"): [write_ordinal_number](#write_ordinal_number).
- Read English number words back into a number: [parse_cardinal](#parse_cardinal).
- Convert a number to binary, octal, hexadecimal or any other base from 2 to 36, and back: [write_radix](#write_radix), [parse_radix](#parse_radix).
- Use unusual digit systems: base −2 with [write_negative_radix](#write_negative_radix) and [parse_negative_radix](#parse_negative_radix), and balanced ternary with [write_balanced_ternary](#write_balanced_ternary) and [parse_balanced_ternary](#parse_balanced_ternary).

**Who uses it:**

- Software engineers who print numbers for people to read, such as invoice amounts in words or "3rd place" labels.
- Embedded engineers who need number formatting without a heap. The library is <abbr title="no_std: the code does not need the Rust standard library, so it runs on small chips and in kernels">`no_std`</abbr> and does not allocate memory.
- Computer scientists and students who study how numbers are written in other [numeral systems](https://en.wikipedia.org/wiki/Numeral_system).
- Historians and editors who read or write Roman numerals in dates, chapter numbers and film credits.

**Main topics:**

- [Roman numerals](https://en.wikipedia.org/wiki/Roman_numerals): letters such as M and X stand for values. The library uses the standard form for 1 to 3999.
- [Cardinal numbers](https://en.wikipedia.org/wiki/Cardinal_numeral): the words for how many, such as "twenty-one".
- [Ordinal numbers](https://en.wikipedia.org/wiki/Ordinal_numeral): the words for a position, such as "twenty-first".
- [Positional notation](https://en.wikipedia.org/wiki/Positional_notation) and [radix](https://en.wikipedia.org/wiki/Radix) (base): each digit has a place value that is a power of the base.
- [Negative base](https://en.wikipedia.org/wiki/Negative_base): a base such as −2 writes every integer without a minus sign.
- [Balanced ternary](https://en.wikipedia.org/wiki/Balanced_ternary): base 3 with the digits −1, 0 and +1.
- [Short scale](https://en.wikipedia.org/wiki/Long_and_short_scales): the English names "billion", "trillion" and so on, where each name is 1000 times the one before.

**A small example** (from the doc tests of the crate):

```rust
use ricemath_numconv::{parse_radix, write_cardinal};
use ricemath_numconv::roman::write_roman;

let mut roman = String::new();
write_roman(1994, &mut roman)?;
assert_eq!(roman, "MCMXCIV");

let mut buffer = [0; 64];
assert_eq!(write_cardinal(-121, &mut buffer)?, "minus one hundred twenty-one");
assert_eq!(parse_radix("-FF", 16)?, -255);
```

## Words to know

- **Integer:** a whole number, such as −3, 0 or 42. See [integer](https://en.wikipedia.org/wiki/Integer).
- **Base (radix):** how many different digits a number system has. Base 10 has ten digits. See [radix](https://en.wikipedia.org/wiki/Radix).
- **Binary:** base 2, with the digits 0 and 1. See [binary number](https://en.wikipedia.org/wiki/Binary_number).
- **Hexadecimal:** base 16, with the digits 0 to 9 and a to f. See [hexadecimal](https://en.wikipedia.org/wiki/Hexadecimal).
- **Place value:** the worth of a digit because of where it stands. See [positional notation](https://en.wikipedia.org/wiki/Positional_notation).
- **Parse:** read text and find the value that it names. See [parsing](https://en.wikipedia.org/wiki/Parsing).
- **Cardinal and ordinal:** "three" is cardinal, "third" is ordinal. See [cardinal numeral](https://en.wikipedia.org/wiki/Cardinal_numeral) and [ordinal numeral](https://en.wikipedia.org/wiki/Ordinal_numeral).
- **Short scale:** the English way to name big numbers. A billion is 10<sup>9</sup>. See [long and short scales](https://en.wikipedia.org/wiki/Long_and_short_scales).
- **Subtractive form:** in Roman numerals, a small letter before a big one is taken away, so IV is 4. See [Roman numerals](https://en.wikipedia.org/wiki/Roman_numerals).
- **Balanced ternary:** base 3 with the digits −1, 0 and +1. This library writes them as `-`, `0` and `+`. See [balanced ternary](https://en.wikipedia.org/wiki/Balanced_ternary).
- **`i128`, `u128`, `u16`:** the Rust types for whole numbers. `i128` has a sign and holds about ±1.7 × 10<sup>38</sup>. `u128` has no sign and holds up to about 3.4 × 10<sup>38</sup>. `u16` has no sign and holds up to 65535. See [integer (computer science)](https://en.wikipedia.org/wiki/Integer_%28computer_science%29).
- **Buffer:** a block of bytes that the caller owns. The write functions put their text in it. See [data buffer](https://en.wikipedia.org/wiki/Data_buffer).
- **Overflow:** a result that is too big for its type. See [integer overflow](https://en.wikipedia.org/wiki/Integer_overflow).
- **<abbr title="A number system that has more than one sign for each digit position, and so needs no minus sign">Signless</abbr>:** the text has no `-` prefix, even for a negative number.

## How the parts fit together

![Map of the three groups of functions. Write functions turn a number into text. Parse functions turn text into a number.](../images/call-map.svg)

- Each group has "write" functions (number to text) and "parse" functions (text to number). A parse function reads what its write function writes.
- **Roman numerals:** [write_roman](#write_roman) and [parse_roman](#parse_roman). They use a `u16` and any text writer.
- **English words:** [write_cardinal](#write_cardinal), [write_ordinal](#write_ordinal) and [write_ordinal_number](#write_ordinal_number) write. [parse_cardinal](#parse_cardinal) reads only the text of `write_cardinal`. There is no parser for ordinals.
- **Digits in a base:** [write_radix](#write_radix), [write_negative_radix](#write_negative_radix) and [write_balanced_ternary](#write_balanced_ternary) write. [parse_radix](#parse_radix), [parse_negative_radix](#parse_negative_radix) and [parse_balanced_ternary](#parse_balanced_ternary) read.
- The usual order: pick the group, call a write function with a buffer, use the text it returns. To go back, give the text to the matching parse function.
- Use `write_cardinal` for "twenty-one" and `write_ordinal_number` for "21st". Use `write_radix` for a normal base and the two other pairs for the special systems.

## Roman numerals

Standard Roman numerals for 1 to 3999.

![MCMXCIV split into M, CM, XC and IV, worth 1000, 900, 90 and 4, which add up to 1994.](../images/roman-parts.svg)

### write_roman

**In plain words:** Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.

**Inputs:** `value` (`u16`, a whole number from 1 to 3999) and `out` (any text writer that the caller gives).

**Result:** Nothing is returned. The numeral is written to `out`, for example `MCMXCIV` for 1994.

**It fails when:** `value` is 0 or above 3999 (invalid input, name `value`). Also when `out` reports a write error.

**Method:** Takes the largest part from a fixed table of 13 parts as often as it fits.

**More detail:** The table holds M, CM, D, CD, C, XC, L, XL, X, IX, V, IV and I with their values. The function walks the table from the biggest part to the smallest. It writes a part and subtracts its value while the rest is large enough. This is a [greedy algorithm](https://en.wikipedia.org/wiki/Greedy_algorithm). It gives the one standard form with [subtractive notation](https://en.wikipedia.org/wiki/Roman_numerals#Subtractive_notation), so 4 is IV and not IIII. The largest result is MMMCMXCIX for 3999.

**How it fits:** [parse_roman](#parse_roman) reads the text back. For English words use [write_cardinal](#write_cardinal).

**Sources:** method in `docs/methods/roman.md#write_roman`; status: complete. Works: Greedy algorithm (not read).

### parse_roman

**In plain words:** Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so `IIII` and `IC` are errors.

**Inputs:** `text` (a string, upper case letters, standard form from I to MMMCMXCIX).

**Result:** The value as a `u16`, from 1 to 3999.

**It fails when:** `text` is not the standard form of a number from 1 to 3999 (invalid input, name `text`). Empty text, lower case letters and extra characters also fail.

**Method:** Adds up the parts from the same table as `write_roman`, then writes the value again and compares it with the text.

**More detail:** A simple reader would accept odd text such as `IIII` or `VX`. This function does not. After it adds up the parts, it writes the sum back with [write_roman](#write_roman). The text must match this output exactly. So each valid number has exactly one accepted spelling. This is a round trip check on the standard form of [Roman numerals](https://en.wikipedia.org/wiki/Roman_numerals).

**How it fits:** It is the inverse of [write_roman](#write_roman). Use [parse_cardinal](#parse_cardinal) for English words instead.

**Sources:** method in `docs/methods/roman.md#parse_roman`; status: complete.

## English words

English names of whole numbers in the short scale. The names go up to "undecillion" (10<sup>36</sup>). They use hyphens and never use "and".

### write_cardinal

**In plain words:** Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.

**Inputs:** `value` (`i128`, any value) and `out` (a byte buffer for the text).

**Result:** The written text, as a slice of `out`. Bytes after the text do not change.

**It fails when:** `out` is too short (length error, name `out`, with the length that is needed). The buffer stays unchanged on this error. All values are valid.

**Method:** Splits the number into groups of three digits and names each group with its short scale word.

**More detail:** A negative value starts with "minus ". The function writes the groups from the largest scale to the units. A group such as 121 becomes "one hundred twenty-one". Tens and units join with a hyphen, as in "twenty-one". It never writes "and". The names use the [short scale](https://en.wikipedia.org/wiki/Long_and_short_scales), so "billion" means 10<sup>9</sup>. The smallest `i128` value works too. The function first counts the bytes, so a buffer that is too short is not touched.

**How it fits:** [parse_cardinal](#parse_cardinal) reads this text back. For "first", "second" use [write_ordinal](#write_ordinal). For "21st" use [write_ordinal_number](#write_ordinal_number).

**Sources:** method in `docs/methods/words.md#write_cardinal`; status: complete. Works: Long and short scales (not read).

### write_ordinal

**In plain words:** Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.

**Inputs:** `value` (`u128`, any value) and `out` (a byte buffer).

**Result:** The written text, as a slice of `out`. Bytes after the text do not change.

**It fails when:** `out` is too short (length error, name `out`, with the length that is needed). The buffer stays unchanged. All values are valid.

**Method:** Writes the cardinal words and changes only the last word to its ordinal form.

**More detail:** The last word changes by a rule. Seven words are special: one becomes first, two second, three third, five fifth, eight eighth, nine ninth and twelve twelfth. A word that ends in "y" becomes "ieth", so twenty becomes twentieth. Other words get "th", so four becomes fourth. Only the last word changes, so 1021 is "one thousand twenty-first". See [ordinal numerals](https://en.wikipedia.org/wiki/Ordinal_numeral). The scale words use the short scale up to "undecillion".

**How it fits:** It uses the same words as [write_cardinal](#write_cardinal). For digits with a suffix, such as "21st", use [write_ordinal_number](#write_ordinal_number). There is no parser for ordinals.

**Sources:** method in `docs/methods/words.md#write_ordinal`; status: complete. Works: Ordinal numeral (not read).

### write_ordinal_number

**In plain words:** Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".

**Inputs:** `value` (`u128`, any value) and `out` (a byte buffer).

**Result:** The written text, as a slice of `out`. Bytes after the text do not change.

**It fails when:** `out` is too short (length error, name `out`, with the length that is needed). The buffer stays unchanged.

**Method:** Writes the decimal digits and then picks the ending from the last two digits.

**More detail:** The ending is `st`, `nd`, `rd` or `th`. A value that ends in 11, 12 or 13 always takes `th`, so 112 is "112th". Otherwise the last digit decides: 1 gives `st`, 2 gives `nd`, 3 gives `rd`, and all others give `th`. This short ending is called an [ordinal indicator](https://en.wikipedia.org/wiki/Ordinal_indicator). The digits are plain decimal digits, with no separators.

**How it fits:** For the same position in words use [write_ordinal](#write_ordinal). For plain digits in base 10 use [write_radix](#write_radix).

**Sources:** method in `docs/methods/words.md#write_ordinal_number`; status: complete. Works: Ordinal indicator (not read).

### parse_cardinal

**In plain words:** Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that `write_cardinal` wrote.

**Inputs:** `text` (a string in the exact form of `write_cardinal`: lower case, single spaces, hyphens in tens such as "twenty-one", short scale names up to "undecillion", an optional "minus " prefix).

**Result:** The value as an `i128`.

**It fails when:** the text is not in the standard form (invalid input, name `text`, with the rule that failed). For example "and", extra zero groups, "minus zero" and wrong order of scale names fail. Also when the value does not fit in `i128` (overflow, function `parse_cardinal`).

**Method:** Reads groups of up to three digits and their scale words, and checks each step for overflow.

**More detail:** This is a strict [parser](https://en.wikipedia.org/wiki/Parsing). It accepts only one spelling for each number, the one that [write_cardinal](#write_cardinal) writes. So "one hundred and one" is an error. Scale names must appear once each and go from large to small. The function adds the groups as negative numbers and flips the sign at the end. This way the smallest `i128` value can be read without a failure.

**How it fits:** It is the inverse of [write_cardinal](#write_cardinal). For digits instead of words use [parse_radix](#parse_radix).

**Sources:** method in `docs/methods/parse.md#parse_cardinal`; status: complete. Works: Long and short scales (not read).

## Digits in a base

Whole numbers as digits in a base from 2 to 36. The digits are `0` to `9` and then `a` to `z`. Parse functions accept upper case and lower case letters.

![The digits 1011 in base minus 2 have place values minus 8, 4, minus 2 and 1, which add up to minus 9. Below, +- in balanced ternary is 3 minus 1, which is 2.](../images/negative-base-weights.svg)

### write_radix

**In plain words:** Writes a whole number in a base from 2 to 36, for example −255 in base 16 as `-ff`. Use it to print binary, octal or hexadecimal numbers.

**Inputs:** `value` (`i128`, any value), `base` (`u32`, from 2 to 36) and `out` (a byte buffer). A buffer of 129 bytes is always enough.

**Result:** The text, as a slice of `out`. A negative value has a leading `-`. Zero is `0`.

**It fails when:** `base` is outside 2 to 36 (invalid input, name `base`). Also when `out` is too short (length error, name `out`). Each error leaves `out` unchanged.

**Method:** Divides by the base again and again and keeps the remainders as digits.

**More detail:** The last remainder is the first digit of the text, so the function collects the digits in reverse order and then copies them the right way round. A digit above 9 is a lower case letter: `a` is 10 and `z` is 35. This is the usual way to write a number in [positional notation](https://en.wikipedia.org/wiki/Positional_notation). The longest text is for the smallest `i128` in base 2: 128 digits and a minus sign, which is 129 bytes.

**How it fits:** [parse_radix](#parse_radix) reads the text back. For a negative base use [write_negative_radix](#write_negative_radix). For base 3 with signed digits use [write_balanced_ternary](#write_balanced_ternary).

**Sources:** method in `docs/methods/radix.md#write_radix`; status: complete.

### parse_radix

**In plain words:** Reads digits in a base from 2 to 36 and gives the number, for example `-FF` in base 16 gives −255.

**Inputs:** `text` (a string with an optional leading `-` and then digits that the base permits; leading zeroes are fine) and `base` (`u32`, from 2 to 36).

**Result:** The value as an `i128`.

**It fails when:** `base` is outside 2 to 36, or `text` has no digits, a `+`, spaces, separators or a digit that is too big for the base (invalid input, name `base` or `text`). Also when the value does not fit in `i128` (overflow, function `parse_radix`).

**Method:** Multiplies the value so far by the base and adds the next digit, with a check for overflow at each step.

**More detail:** This is the method of [Horner](https://en.wikipedia.org/wiki/Horner%27s_method): for the digits 1, 0, 1 in base 2 the steps are 1, then 1 × 2 + 0 = 2, then 2 × 2 + 1 = 5. The function does the work on the size of the number without its sign, so it can return the smallest `i128` value. Letters can be upper or lower case.

**How it fits:** It is the inverse of [write_radix](#write_radix). For a negative base use [parse_negative_radix](#parse_negative_radix).

**Sources:** method in `docs/methods/radix.md#parse_radix`; status: complete.

### write_negative_radix

**In plain words:** Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is `1011`. Use it to study or test this unusual number system.

**Inputs:** `value` (`i128`, any value), `base` (`u32`, from 2 to 36; the real base is −`base`) and `out` (a byte buffer). A buffer of 129 bytes is always enough.

**Result:** The text, as a slice of `out`. It has no sign and no leading zeroes, except `0` for zero.

**It fails when:** `base` is outside 2 to 36 (invalid input, name `base`). Also when `out` is too short (length error, name `out`). Each error leaves `out` unchanged.

**Method:** Takes the remainder that is not negative at each step, then divides by the negative base.

**More detail:** In a [negative base](https://en.wikipedia.org/wiki/Negative_base) the place values change sign: in base −2 they are 1, −2, 4, −8 and so on. So `1011` is −8 + 0 − 2 + 1 = −9. Every integer, positive or negative, has exactly one signless text. The function uses [Euclidean division](https://en.wikipedia.org/wiki/Euclidean_division), which always gives a remainder from 0 up to the base minus 1.

**How it fits:** [parse_negative_radix](#parse_negative_radix) reads the text back. For a normal base use [write_radix](#write_radix).

**Sources:** method in `docs/methods/radix.md#write_negative_radix`; status: complete. Works: Negative base (not read).

### parse_negative_radix

**In plain words:** Reads signless digits in a negative base such as −2 and gives the number. For example `1011` in base −2 gives −9.

**Inputs:** `text` (a string of digits that the base permits, upper or lower case, leading zeroes fine; no sign, no spaces, not empty) and `base` (`u32`, from 2 to 36; the real base is −`base`).

**Result:** The value as an `i128`.

**It fails when:** `base` is outside 2 to 36, or `text` is empty or has a bad character (invalid input, name `base` or `text`). Also when the value does not fit in `i128` (overflow, function `parse_negative_radix`).

**Method:** Multiplies the value so far by the negative base and adds the next digit, with a check for overflow at each step.

**More detail:** The steps are the same as in [parse_radix](#parse_radix), but the multiplier is negative. For `1011` in base −2: 1, then 1 × (−2) + 0 = −2, then −2 × (−2) + 1 = 5, then 5 × (−2) + 1 = −9. The function checks each step for overflow.

**How it fits:** It is the inverse of [write_negative_radix](#write_negative_radix). The sign is in the digits, so do not put a `-` in `text`.

**Sources:** method in `docs/methods/radix.md#parse_negative_radix`; status: complete. Works: Negative base (not read).

### write_balanced_ternary

**In plain words:** Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is `+-`. Use it to study this system, which some early computers used.

**Inputs:** `value` (`i128`, any value) and `out` (a byte buffer). A buffer of 129 bytes is always enough.

**Result:** The text, as a slice of `out`, with the characters `-` (worth −1), `0` and `+` (worth +1). It has no leading zeroes, except `0` for zero, and no sign prefix.

**It fails when:** `out` is too short (length error, name `out`). The buffer stays unchanged.

**Method:** Divides by 3 and turns a remainder of 2 into the digit −1 with a carry of 1.

**More detail:** [Balanced ternary](https://en.wikipedia.org/wiki/Balanced_ternary) has place values 1, 3, 9, 27 and so on. A digit takes away or adds that value. So `+-` is 3 − 1 = 2. A negative number is the same text with `+` and `-` swapped, so no sign is needed. Every integer has exactly one text.

**How it fits:** [parse_balanced_ternary](#parse_balanced_ternary) reads the text back. For ordinary digits use [write_radix](#write_radix) with base 3.

**Sources:** method in `docs/methods/radix.md#write_balanced_ternary`; status: complete. Works: Balanced ternary (not read).

### parse_balanced_ternary

**In plain words:** Reads balanced ternary text made of `-`, `0` and `+` and gives the number. For example `+-` gives 2.

**Inputs:** `text` (a string of the characters `-`, `0` and `+`; leading zeroes are fine; not empty).

**Result:** The value as an `i128`.

**It fails when:** `text` is empty or has any other character (invalid input, name `text`). Also when the value does not fit in `i128` (overflow, function `parse_balanced_ternary`).

**Method:** Multiplies the value so far by 3 and adds the next digit (−1, 0 or +1), with a check for overflow at each step.

**More detail:** Each step is the same as in [parse_radix](#parse_radix), but a digit can be negative. For `+-`: 1, then 1 × 3 + (−1) = 2. The text can be as long as the number needs, so a long text can overflow `i128`.

**How it fits:** It is the inverse of [write_balanced_ternary](#write_balanced_ternary). It differs from [parse_radix](#parse_radix) because `-` here is a digit and not a sign.

**Sources:** method in `docs/methods/radix.md#parse_balanced_ternary`; status: complete. Works: Balanced ternary (not read).

## Fractions and mixed numbers

Exact fractions as an `i128` numerator and a `u128` denominator in lowest terms. They are in `ricemath_numconv::fraction`. All work is done with integers; a value that does not fit gives an overflow error.

### decimal_text_to_fraction

**In plain words:** Reads a decimal text such as `0.125`, `-0.75` or `2.5E2` as an exact fraction.

**Inputs:** `text` (optional sign, digits with an optional point, optional exponent).

**Result:** `(i128, u128)`: numerator and denominator in lowest terms.

**It fails when:** `text` is not a decimal number (invalid input, name `text`), or the reduced value does not fit (overflow).

**Example:** `decimal_text_to_fraction("0.125")` gives `(1, 8)`.

**Sources:** method in `docs/methods/exact.md#decimal_text_to_fraction`; status: complete.

### float_to_fraction_exact

**In plain words:** Gives the exact value of a double as a fraction: `0.1` is really 3602879701896397/36028797018963968.

**Inputs:** `x` (`f64`, finite).

**Result:** `(i128, u128)` in lowest terms; the denominator is a power of two.

**It fails when:** `x` is NaN or infinite (invalid input, name `x`), or the value does not fit (overflow).

**Example:** `float_to_fraction_exact(0.5)` gives `(1, 2)`.

**Sources:** method in `docs/methods/exact.md#float_to_fraction_exact`; status: complete.

### best_fraction

**In plain words:** Finds the fraction nearest to a double with a denominator up to a limit, for example 355/113 for pi with a limit of 1000.

**Inputs:** `x` (`f64`, finite) and `max_denominator` (`u64`, at least 1).

**Result:** `(i128, u128)` in lowest terms. On an exact tie the smaller denominator wins.

**It fails when:** `x` is not finite, `max_denominator` is 0, or the exact value of `x` does not fit (overflow).

**Example:** `best_fraction(core::f64::consts::PI, 1000)` gives `(355, 113)`.

**Sources:** method in `docs/methods/exact.md#best_fraction`; status: complete.

### best_fraction_exact

**In plain words:** Like best_fraction, for an exact fraction `num/den`.

**Inputs:** `num` (`i128`), `den` (`u128`, at least 1) and `max_denominator` (`u64`, at least 1).

**Result:** `(i128, u128)` in lowest terms.

**It fails when:** `den` is 0 or `max_denominator` is 0 (invalid input), or a result does not fit (overflow).

**Example:** `best_fraction_exact(333, 1000, 10)` gives `(1, 3)`.

**Sources:** method in `docs/methods/exact.md#best_fraction_exact`; status: complete.

### best_fraction_text

**In plain words:** Like best_fraction, for a decimal text: `0.333` is read as 333/1000, not as a double.

**Inputs:** `text` (a decimal text) and `max_denominator` (`u64`, at least 1).

**Result:** `(i128, u128)` in lowest terms.

**It fails when:** The errors of decimal_text_to_fraction and best_fraction_exact.

**Example:** `best_fraction_text("0.3333", 10)` gives `(1, 3)`.

**Sources:** method in `docs/methods/exact.md#best_fraction_text`; status: complete.

### nearest_fraction_of

**In plain words:** Rounds a number to the nearest multiple of 1/`denominator` and gives a mixed number: 2.3 with 16 is 2 5/16.

**Inputs:** `x` (`f64`, finite) and `denominator` (`u64`, at least 1).

**Result:** `(whole, num, den)` as `(i128, i128, u128)`, in lowest terms. `whole` is the integer part toward zero, `num` has the sign of the value, and a tie goes to the even numerator before the reduction.

**It fails when:** `x` is not finite or `denominator` is 0 (invalid input), or the result does not fit (overflow).

**Example:** `nearest_fraction_of(2.3, 16)` gives `(2, 5, 16)`.

**Sources:** method in `docs/methods/exact.md#nearest_fraction_of`; status: complete.

### nearest_fraction_error

**In plain words:** Gives the error `x - result` of nearest_fraction_of.

**Inputs:** The same as nearest_fraction_of.

**Result:** An `f64`. It is the nearest `f64` to the exact error, so small errors keep their digits.

**It fails when:** The same as nearest_fraction_of.

**Example:** `nearest_fraction_error(2.3, 16)` is about -0.0125.

For `nearest_fraction_error_u`, see [numbers with an uncertainty](../guide/numbers-with-an-uncertainty.md).
It takes a measured input and an exact denominator setting.

**Sources:** method in `docs/methods/exact.md#nearest_fraction_error`; status: complete.

### write_mixed

**In plain words:** Writes an improper fraction as a mixed number: `2 5/16`, `-2 5/16`, `5/16`, `3`, `0`.

**Inputs:** `num` (`i128`), `den` (`u128`, at least 1) and `out` (a byte buffer).

**Result:** The text, borrowed from `out`. The fraction is reduced first.

**It fails when:** `den` is 0 (invalid input), or `out` is too short (length; `out` stays unchanged).

**Example:** `write_mixed(-37, 16, &mut out)` gives `-2 5/16`.

**Sources:** method in `docs/methods/exact.md#write_mixed`; status: complete.

### write_fraction

**In plain words:** Writes a fraction in lowest terms as `37/16`.

**Inputs:** `num` (`i128`), `den` (`u128`, at least 1) and `out`.

**Result:** The text, borrowed from `out`. A whole number is written as `3/1`.

**It fails when:** `den` is 0 (invalid input), or `out` is too short (length).

**Example:** `write_fraction(74, 32, &mut out)` gives `37/16`.

**Sources:** method in `docs/methods/exact.md#write_fraction`; status: complete.

### parse_fraction

**In plain words:** Reads `37/16`, `2 5/16`, `-1 1/2`, `3` or a single Unicode fraction character, alone or after a whole number.

**Inputs:** `text`. The sign is the first character and applies to the whole value.

**Result:** `(i128, u128)` in lowest terms.

**It fails when:** The denominator is 0 or the text is something else (invalid input, name `den` or `text`), or the value does not fit (overflow).

**Example:** `parse_fraction("2\u{BD}")` gives `(5, 2)`.

**Sources:** method in `docs/methods/exact.md#parse_fraction`; status: complete.

### is_terminating_decimal

**In plain words:** Tells whether a denominator gives a decimal that ends (only the prime factors 2 and 5).

**Inputs:** `den` (`u128`; pass the reduced denominator).

**Result:** A `bool`. Zero gives `false`.

**It fails when:** It never fails.

**Example:** `is_terminating_decimal(8)` is `true`; `is_terminating_decimal(3)` is `false`.

**Sources:** method in `docs/methods/exact.md#is_terminating_decimal`; status: complete.

### decimal_digits_needed

**In plain words:** Gives the number of decimal places that a terminating decimal needs: the larger exponent of 2 and 5 in the denominator.

**Inputs:** `den` (`u128`, reduced).

**Result:** A `u32`.

**It fails when:** `den` is 0 or has another prime factor (invalid input, name `den`).

**Example:** `decimal_digits_needed(8)` gives 3.

**Sources:** method in `docs/methods/exact.md#decimal_digits_needed`; status: complete.

### fraction_to_decimal_text

**In plain words:** Writes a fraction with a fixed number of decimal places, using integers only, and tells whether a digit was lost.

**Inputs:** `num`, `den`, `digits` (`u32`, at most 100), `rounding` (`HalfEven`, `HalfUp` away from zero, or `TowardZero`) and `out`.

**Result:** The text and `exact` (true when no digit was lost). A result that rounds to zero has no sign.

**It fails when:** `den` is 0 or `digits` is above 100 (invalid input), `den` is above `u128::MAX / 10` in a step (overflow), or `out` is too short.

**Example:** `fraction_to_decimal_text(2, 3, 2, Rounding::HalfEven, &mut out)` gives `("0.67", false)`.

**Sources:** method in `docs/methods/exact.md#fraction_to_decimal_text`; status: complete.

### write_feet_inches

**In plain words:** Writes a length in inches as feet and inches with the nearest fraction of an inch: 63.44 with 16 is `5' 3 7/16"`.

**Inputs:** `total_inches` (`f64`, finite), `denominator` (`u64`, at least 1) and `out`.

**Result:** The text. Rounding is done on the total, so 11 16/16 inches carries into the next foot. A length under one foot has no feet part.

**It fails when:** The errors of nearest_fraction_of, or `out` is too short.

**Example:** `write_feet_inches(63.44, 16, &mut out)` gives `5' 3 7/16"`.

**Sources:** method in `docs/methods/exact.md#write_feet_inches`; status: complete.

## Fractions in other languages

The plain Rust call comes first on each page above. These languages have the 14 fraction functions now:

- **C** (`capi/include/ricemath_numconv.h`): `rm_numconv_<name>` for each function, with a status code, a detail record and caller buffers. The C library has `double` only, because Rust has no `f32` form. A fraction is a signed numerator `RmI128` and an unsigned denominator `RmU128`, each in two 64-bit halves, as the present big integers are. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1. A larger value gives status 3 (overflow). `fraction_to_decimal_text` takes `rounding` 0 (half even), 1 (half up) or 2 (toward zero), and writes `exact` as one byte (1 or 0). A bad rounding code gives status 1.
- **Python** (`pyrmathnumconv`): the same names. A fraction result is a `fractions.Fraction`. `nearest_fraction_of` gives the tuple `(whole, num, den)` of integers, because the result is not reduced. `fraction_to_decimal_text` takes `rounding` as `'half-even'`, `'half-up'` or `'toward-zero'` and gives `(text, exact)`. Errors are `NumconvError` and `NumconvOverflowError`. Text is UTF-8.

Example (the gate runs it as a doctest):

```python
>>> from pyrmathnumconv import best_fraction
>>> best_fraction(3.141592653589793, 10)
Fraction(22, 7)
```

- **C#, Java, R and Fortran**: the same 14 functions with the names of each language (see its README). A fraction is a pair of integers; a value that does not fit gives an overflow error.
- **Perl** (`Math::RiceMath::Numconv::Fraction`): the same names. A fraction is a hash ref `{ num => '...', den => '...' }` of decimal strings. Text is UTF-8. The Perl tests need `FFI::Platypus`.
- **MATLAB and Octave** (`ricemath.numconv`): the same 14 functions with the same names. They take scalars only. A fraction is a struct `{num, den}` of decimal digit text; `nearest_fraction_of` gives `{whole, num, den}`; `fraction_to_decimal_text` gives `{text, exact}`.

- **COBOL** (`cobol/`): all 14 functions, called directly from the C library with no wrapper. A fraction is a signed 128-bit numerator and an unsigned 128-bit denominator. A double goes `BY VALUE` as `FLOAT-LONG`. See `cobol/README.md`.

The Excel XLL has all the functions as text results.

### Fractions in Go, Ada, JavaScript and the Excel add-in

These four languages have the 14 fraction functions now. Each is a port or a wrapper of the Rust functions of `docs/expansion/fractions-and-mixed-numbers-rs.md`. Each returns the same result as Rust for the reference file `tests/fixtures/fraction.tsv`. A bad input gives that language's error, as for the other functions.

- **Go** (`go/fraction.go`): `DecimalTextToFraction`, `FloatToFractionExact`, `BestFraction`, `BestFractionExact`, `BestFractionText`, `NearestFractionOf`, `NearestFractionError`, `WriteMixed`, `WriteFraction`, `ParseFraction`, `IsTerminatingDecimal`, `DecimalDigitsNeeded`, `FractionToDecimalText`, `WriteFeetInches`. A fraction is `Fraction{Num, Den *big.Int}`; `NearestFractionOf` gives `Mixed{Whole, Num, Den}`. Rounding is `HalfEven`, `HalfUp` or `TowardZero`. A 128-bit value that does not fit gives `ErrOverflow`; a bad argument gives `ErrInvalidInput`. Text is returned as a Go string, so no buffer error exists.
- **Ada** (`Ricemath_Numconv.Fraction`): the same names with underscores, for example `Best_Fraction`. A fraction is `Fraction_Value (Num : Int128; Den : U128)`. Results are values: `Fraction_Result`, `Mixed_Result` and `Decimal_Result` hold `Ok` or an `Error`. Writers fill a caller buffer and give `Length` when it is too short. A tie or a bad value is handled as in Rust.
- **JavaScript and WebAssembly** (`wasm/js`): `decimalTextToFraction`, `floatToFractionExact`, `bestFraction`, `bestFractionExact`, `bestFractionText`, `nearestFractionOf`, `nearestFractionError`, `writeMixed`, `writeFraction`, `parseFraction`, `isTerminatingDecimal`, `decimalDigitsNeeded`, `fractionToDecimalText`, `writeFeetInches`. A numerator and a denominator are `BigInt` (`{ num, den }`); a limit or a denominator argument is a `BigInt` or a safe integer from 1 to 2^64 - 1. `fractionToDecimalText` gives `{ text, exact }`. Errors are `NumconvError`.
- **Excel add-in** (namespace `NUMCONV`): the functions give text such as `2 5/16`, and a second function gives the number. `BEST_FRACTION` gives `22/7`, `BEST_FRACTION_MIXED` gives `3 1/7`, `BEST_FRACTION_VALUE` gives the number. The other functions are `DECIMAL_TEXT_TO_FRACTION`, `FLOAT_TO_FRACTION_EXACT`, `BEST_FRACTION_EXACT`, `BEST_FRACTION_TEXT`, `NEAREST_FRACTION_OF`, `NEAREST_FRACTION_ERROR`, `WRITE_MIXED`, `WRITE_FRACTION`, `PARSE_FRACTION`, `PARSE_FRACTION_VALUE`, `IS_TERMINATING_DECIMAL`, `DECIMAL_DIGITS_NEEDED`, `FRACTION_TO_DECIMAL_TEXT` and `WRITE_FEET_INCHES`. An Excel number is a double, so a whole-number argument is at most 2^53. `FRACTION_TO_DECIMAL_TEXT` gives the text only; it does not give the `exact` flag, because a cell holds one value. `NEAREST_FRACTION_OF` gives one mixed number as text, not the three parts, for the same reason. A bad input gives `#NUM!`.

Example (the Go gate runs it as `ExampleBestFraction`):

```go
f, _ := numconv.BestFraction(math.Pi, 10)
fmt.Printf("%s/%s\n", f.Num, f.Den) // 22/7
```

## Coverage by language

Each language folder has each function of the C header. The gate checks this with `tools/check_language_functions.py`. A function that a folder lacks must be in `docs/language-coverage.md` with a reason. Today the table has no entry.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-numconv/blob/main/LICENSE-APACHE), at your option.

## Number types

Each function `name` takes `f64`. The same function has more forms:

- `name_f32` takes `f32`. It calculates in `f64` and rounds the result one time.
- `name_u` takes measured numbers, that is, numbers with an uncertainty.
- `name_ratio` takes integers and exact ratios. A ratio is a pair `(numerator, denominator)`.

The `_ratio` form rounds each ratio to `f64` one time before it calculates. Its result is exact only when the
exact answer is the same fraction as the input. Otherwise the result is the nearest fraction that the function gives.

An integer of 64 bits that `f64` cannot hold is an error. The function does not round it. For example,
`9_007_199_254_740_993_i64` is refused, because `f64` has no such number.

The list of all forms is in [docs/number-forms.tsv](../number-forms.tsv). It has one line for each function.

Examples, one for each form:

```rust
use ricemath_numconv::fraction::{best_fraction, best_fraction_f32, best_fraction_ratio};

assert_eq!(best_fraction(0.375, 10)?, (3, 8));
assert_eq!(best_fraction_f32(0.375, 10)?, (3, 8));
assert_eq!(best_fraction_ratio((3_i64, 8_i64), 10)?, (3, 8));
# Ok::<(), ricemath_numconv::Error>(())
```

<!-- user-page -->
