//! Print the Blood reference table from embedded inputs and actual Rust calls.
//! No fixture file is read. The output is a fresh build artifact.

#[path = "blood_table/exact.rs"]
mod blood_exact;

use core::fmt::{self, Display};
use ricemath_numconv::roman::{parse_roman, write_roman};
use ricemath_numconv::{
    Error, parse_balanced_ternary, parse_cardinal, parse_negative_radix, parse_radix,
    write_balanced_ternary, write_cardinal, write_negative_radix, write_ordinal,
    write_ordinal_number, write_radix,
};
use std::io::{self, Write};

const CARDINAL: &[i128] = &[
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
    19,
    20,
    21,
    22,
    23,
    24,
    25,
    26,
    27,
    28,
    29,
    30,
    31,
    32,
    33,
    34,
    35,
    36,
    37,
    38,
    39,
    40,
    41,
    42,
    43,
    44,
    45,
    46,
    47,
    48,
    49,
    50,
    51,
    52,
    53,
    54,
    55,
    56,
    57,
    58,
    59,
    60,
    61,
    62,
    63,
    64,
    65,
    66,
    67,
    68,
    69,
    70,
    71,
    72,
    73,
    74,
    75,
    76,
    77,
    78,
    79,
    80,
    81,
    82,
    83,
    84,
    85,
    86,
    87,
    88,
    89,
    90,
    91,
    92,
    93,
    94,
    95,
    96,
    97,
    98,
    99,
    100,
    101,
    102,
    103,
    104,
    105,
    106,
    107,
    108,
    109,
    110,
    111,
    112,
    113,
    114,
    115,
    116,
    117,
    118,
    119,
    120,
    199,
    200,
    999,
    1000,
    1001,
    1010,
    1100,
    1999,
    12_345,
    100_000,
    999_999,
    1_000_000,
    1_000_001,
    1_001_000_000,
    9_223_372_036_854_775_807,
    18_446_744_073_709_551_616,
    1_000_000_000_000_000_000_000_000_000_000_000_000,
    170_141_183_460_469_231_731_687_303_715_884_105_727,
    -170_141_183_460_469_231_731_687_303_715_884_105_728,
    -42,
];
const ORDINAL: &[u128] = &[
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
    12,
    13,
    14,
    15,
    16,
    17,
    18,
    19,
    20,
    21,
    22,
    23,
    24,
    25,
    26,
    27,
    28,
    29,
    30,
    31,
    32,
    33,
    34,
    35,
    36,
    37,
    38,
    39,
    40,
    41,
    42,
    43,
    44,
    45,
    46,
    47,
    48,
    49,
    50,
    51,
    52,
    53,
    54,
    55,
    56,
    57,
    58,
    59,
    60,
    61,
    62,
    63,
    64,
    65,
    66,
    67,
    68,
    69,
    70,
    71,
    72,
    73,
    74,
    75,
    76,
    77,
    78,
    79,
    80,
    81,
    82,
    83,
    84,
    85,
    86,
    87,
    88,
    89,
    90,
    91,
    92,
    93,
    94,
    95,
    96,
    97,
    98,
    99,
    100,
    101,
    102,
    103,
    104,
    105,
    106,
    107,
    108,
    109,
    110,
    111,
    112,
    113,
    114,
    115,
    116,
    117,
    118,
    119,
    120,
    199,
    200,
    999,
    1000,
    1001,
    1010,
    1100,
    1999,
    12_345,
    100_000,
    999_999,
    1_000_000,
    1_000_001,
    1_001_000_000,
    9_223_372_036_854_775_807,
    18_446_744_073_709_551_616,
    1_000_000_000_000_000_000_000_000_000_000_000_000,
    170_141_183_460_469_231_731_687_303_715_884_105_727,
];
const INVALID_CARDINAL: &[&str] = &[
    "",
    " ",
    " one",
    "one ",
    "one  hundred",
    "one\thundred",
    "one\nhundred",
    "One",
    "ONE",
    "one and two",
    "one hundred and one",
    "minus zero",
    "minus",
    "minus minus one",
    "negative one",
    "+one",
    "1",
    "one-hundred",
    "twenty one",
    "twenty-zero",
    "twenty-ten",
    "twenty--one",
    "-one",
    "one-",
    "ten-one",
    "zero one",
    "one zero",
    "zero thousand",
    "one thousand zero",
    "hundred",
    "ten hundred",
    "one hundred hundred",
    "one hundred one hundred",
    "one one",
    "one million one million",
    "one thousand one million",
    "one thousand million",
    "one million zero thousand",
    "one millions",
    "one duodecillion",
    "first",
    "one\u{a0}hundred",
    "é",
    "💯",
    "one\0",
    "one thousand ",
    "million",
];
const INVALID_ROMAN: &[&str] = &[
    "", "IIII", "IC", "VX", "IXI", "MMMM", "iv", "X ", "VV", "CMC", "I I", "MCMXCIV!", "Ⅳ", "Ié",
    " IX", "IX\n",
];

/// Write one result. Errors use their Rust variant name.
fn row<T: Display>(
    out: &mut impl Write,
    name: &str,
    inputs: &str,
    result: Result<T, Error>,
) -> io::Result<()> {
    match result {
        Ok(value) => writeln!(out, "{name}\t{inputs}\t{value}"),
        Err(error) => {
            let variant = match error {
                Error::InvalidInput { .. } => "InvalidInput",
                Error::Length { .. } => "Length",
                Error::Overflow { .. } => "Overflow",
                Error::Write => "Write",
                _ => return Err(io::Error::other("unknown error variant")),
            };
            writeln!(out, "{name}\t{inputs}\t{variant}")?;
            writeln!(out, "Error.{variant}\t{error}")
        }
    }
}

/// Keep each text input on one tab-separated line.
fn text_input(text: &str) -> String {
    text.chars().flat_map(char::escape_default).collect()
}

/// A native Rust writer that returns the writer error.
struct Reject;
impl fmt::Write for Reject {
    fn write_str(&mut self, _: &str) -> fmt::Result {
        Err(fmt::Error)
    }
}

/// Exercise both normal and every short buffer length for a signed input.
fn cardinal_rows(out: &mut impl Write, value: i128) -> io::Result<()> {
    let mut buffer = [0; 1024];
    let result = write_cardinal(value, &mut buffer);
    let length = result.as_ref().map_or(0, |text| text.len());
    row(out, "write_cardinal", &format!("{value}\t1024"), result)?;
    for size in 0..length {
        row(
            out,
            "write_cardinal",
            &format!("{value}\t{size}"),
            write_cardinal(
                value,
                buffer
                    .get_mut(..size)
                    .ok_or_else(|| io::Error::other("buffer size"))?,
            ),
        )?;
    }
    let text = write_cardinal(value, &mut buffer).map_err(io::Error::other)?;
    row(
        out,
        "parse_cardinal",
        &text_input(text),
        parse_cardinal(text),
    )
}

/// A Rust words function over unsigned integers.
type UnsignedWriter = for<'a> fn(u128, &'a mut [u8]) -> Result<&'a str, Error>;

/// Exercise both unsigned writers and each of their short-buffer cases.
fn ordinal_rows(out: &mut impl Write, value: u128) -> io::Result<()> {
    let writers: [(&str, UnsignedWriter); 2] = [
        ("write_ordinal", write_ordinal),
        ("write_ordinal_number", write_ordinal_number),
    ];
    for (name, writer) in writers {
        let mut buffer = [0; 1024];
        let result = writer(value, &mut buffer);
        let length = result.as_ref().map_or(0, |text| text.len());
        row(out, name, &format!("{value}\t1024"), result)?;
        for size in 0..length {
            row(
                out,
                name,
                &format!("{value}\t{size}"),
                writer(
                    value,
                    buffer
                        .get_mut(..size)
                        .ok_or_else(|| io::Error::other("buffer size"))?,
                ),
            )?;
        }
    }
    Ok(())
}

/// Build all reference rows without a cached expected result.
fn roman_rows(out: &mut impl Write) -> io::Result<()> {
    for value in 1..=3999 {
        let mut text = String::new();
        let result = write_roman(value, &mut text).map(|()| text.clone());
        row(out, "write_roman", &value.to_string(), result)?;
        row(out, "parse_roman", &text, parse_roman(&text))?;
    }
    for value in [0, 4000, u16::MAX] {
        row(
            out,
            "write_roman",
            &value.to_string(),
            write_roman(value, &mut String::new()).map(|()| String::new()),
        )?;
    }
    row(
        out,
        "write_roman",
        "1\tReject",
        write_roman(1, &mut Reject).map(|()| String::new()),
    )?;
    let long_roman = "M".repeat(70_000);
    for text in INVALID_ROMAN
        .iter()
        .copied()
        .chain(core::iter::once(long_roman.as_str()))
    {
        row(out, "parse_roman", &text_input(text), parse_roman(text))?;
    }
    Ok(())
}

/// Emit the parser and words reference inputs.
fn words_rows(out: &mut impl Write) -> io::Result<()> {
    for &value in CARDINAL {
        cardinal_rows(out, value)?;
    }
    for value in [i128::MIN, i128::MAX] {
        cardinal_rows(out, value)?;
    }
    let mut power = 1_i128;
    for _ in 0..=38 {
        for value in [power - 1, power, power + 1] {
            cardinal_rows(out, value)?;
            cardinal_rows(out, -value)?;
        }
        power = power.checked_mul(10).unwrap_or(power);
    }
    for &value in ORDINAL {
        ordinal_rows(out, value)?;
    }
    ordinal_rows(out, u128::MAX)?;
    for text in INVALID_CARDINAL {
        row(
            out,
            "parse_cardinal",
            &text_input(text),
            parse_cardinal(text),
        )?;
    }
    for magnitude in [
        i128::MIN.unsigned_abs(),
        i128::MIN.unsigned_abs() + 1,
        u128::MAX,
    ] {
        let mut buffer = [0; 1024];
        let ordinal = write_ordinal(magnitude, &mut buffer).map_err(io::Error::other)?;
        let cardinal = [("eighth", "eight"), ("ninth", "nine"), ("fifth", "five")]
            .into_iter()
            .find_map(|(suffix, word)| {
                ordinal
                    .strip_suffix(suffix)
                    .map(|prefix| format!("{prefix}{word}"))
            })
            .ok_or_else(|| io::Error::other("ordinal suffix"))?;
        row(out, "parse_cardinal", &cardinal, parse_cardinal(&cardinal))?;
        let negative = format!("minus {cardinal}");
        row(out, "parse_cardinal", &negative, parse_cardinal(&negative))?;
    }
    for text in [
        "nine hundred ninety-nine undecillion",
        "nine hundred ninety-nine undecillion and",
    ] {
        row(
            out,
            "parse_cardinal",
            &text_input(text),
            parse_cardinal(text),
        )?;
    }
    Ok(())
}

/// Inputs cover every radix fixture, signed endpoints, and every digit base.
const RADIX_VALUES: &[i128] = &[
    0,
    1,
    -1,
    2,
    -2,
    9,
    -9,
    10,
    -10,
    35,
    -35,
    -36,
    36,
    -255,
    255,
    1000,
    -1000,
    -65535,
    65535,
    18_446_744_073_709_551_616,
    -18_446_744_073_709_551_616,
    -i128::MAX,
    i128::MAX,
    i128::MIN,
    i128::MIN + 1,
    i128::MAX - 1,
];

/// Emit native calls with normal, exact, empty and short output buffers.
fn radix_case(out: &mut impl Write, value: i128, base: u32) -> io::Result<()> {
    let mut buffer = [0; 129];
    let writers: [(&str, RadixWriter); 2] = [
        ("write_radix", write_radix),
        ("write_negative_radix", write_negative_radix),
    ];
    for (name, writer) in writers {
        let text = writer(value, base, &mut buffer)
            .map_err(io::Error::other)?
            .to_owned();
        let length = text.len();
        for size in [129, 0, length - 1, length] {
            row(
                out,
                name,
                &format!("{value}\t{base}\t{size}"),
                writer(
                    value,
                    base,
                    buffer
                        .get_mut(..size)
                        .ok_or_else(|| io::Error::other("buffer size"))?,
                ),
            )?;
        }
        let parser = if name == "write_radix" {
            parse_radix
        } else {
            parse_negative_radix
        };
        let parser_name = if name == "write_radix" {
            "parse_radix"
        } else {
            "parse_negative_radix"
        };
        row(
            out,
            parser_name,
            &format!("{}\t{base}", text_input(&text)),
            parser(&text, base),
        )?;
    }
    Ok(())
}

/// A Rust radix writer over a signed integer and a positive base size.
type RadixWriter = for<'a> fn(i128, u32, &'a mut [u8]) -> Result<&'a str, Error>;

/// Emit balanced ternary normal, exact and short buffer calls.
fn balanced_case(out: &mut impl Write, value: i128) -> io::Result<()> {
    let mut buffer = [0; 129];
    let text = write_balanced_ternary(value, &mut buffer)
        .map_err(io::Error::other)?
        .to_owned();
    for size in [129, 0, text.len() - 1, text.len()] {
        row(
            out,
            "write_balanced_ternary",
            &format!("{value}\t{size}"),
            write_balanced_ternary(
                value,
                buffer
                    .get_mut(..size)
                    .ok_or_else(|| io::Error::other("buffer size"))?,
            ),
        )?;
    }
    row(
        out,
        "parse_balanced_ternary",
        &text_input(&text),
        parse_balanced_ternary(&text),
    )
}

/// Generate all six declaration rows, including error precedence.
fn radix_rows(out: &mut impl Write) -> io::Result<()> {
    for &value in RADIX_VALUES {
        balanced_case(out, value)?;
        for base in 2..=36 {
            radix_case(out, value, base)?;
        }
    }
    for value in -256..=256 {
        balanced_case(out, value)?;
        for base in [2, 36] {
            radix_case(out, value, base)?;
        }
    }
    // All power-of-two edges used by the Rust arithmetic properties.
    for shift in 0..127 {
        let power = 1_i128 << shift;
        for offset in -1..=1 {
            for value in [power + offset, -power + offset] {
                balanced_case(out, value)?;
                for base in [2, 36] {
                    radix_case(out, value, base)?;
                }
            }
        }
    }
    for base in [0, 1, 37, u32::MAX] {
        let mut buffer = [];
        row(
            out,
            "write_radix",
            &format!("1\t{base}\t0"),
            write_radix(1, base, &mut buffer),
        )?;
        row(
            out,
            "write_negative_radix",
            &format!("1\t{base}\t0"),
            write_negative_radix(1, base, &mut buffer),
        )?;
        row(
            out,
            "parse_radix",
            &format!("\t{base}"),
            parse_radix("", base),
        )?;
        row(
            out,
            "parse_negative_radix",
            &format!("\t{base}"),
            parse_negative_radix("", base),
        )?;
    }
    radix_parse_errors(out)
}

/// Emit parser invalid inputs and overflow precedence cases.
fn radix_parse_errors(out: &mut impl Write) -> io::Result<()> {
    for (text, base) in [
        ("", 2),
        ("-", 2),
        ("+1", 2),
        (" 1", 2),
        ("1 ", 2),
        ("1_0", 2),
        ("é", 2),
        ("2", 2),
        ("--1", 2),
        ("1\n", 2),
        ("0001", 2),
        ("-0", 2),
        ("-FF", 16),
        ("Z", 36),
        ("170141183460469231731687303715884105728", 10),
        ("-170141183460469231731687303715884105729", 10),
        ("340282366920938463463374607431768211455", 10),
        ("340282366920938463463374607431768211456", 10),
        ("170141183460469231731687303715884105728!", 10),
        ("340282366920938463463374607431768211456!", 10),
    ] {
        row(
            out,
            "parse_radix",
            &format!("{}\t{base}", text_input(text)),
            parse_radix(text, base),
        )?;
    }
    for text in ["", "-1", "+1", " 1", "1_0", "é", "2", "0001", "Z"] {
        let base = if text == "Z" { 36 } else { 2 };
        row(
            out,
            "parse_negative_radix",
            &format!("{}\t{base}", text_input(text)),
            parse_negative_radix(text, base),
        )?;
    }
    for text in ["", "1", "2", " +", "+ ", "é", "_", "\n", "00+", "-"] {
        row(
            out,
            "parse_balanced_ternary",
            &text_input(text),
            parse_balanced_ternary(text),
        )?;
    }
    for digit in ["+", "-"] {
        let text = digit.repeat(100);
        row(
            out,
            "parse_balanced_ternary",
            &text,
            parse_balanced_ternary(&text),
        )?;
        let invalid = format!("{text}!");
        row(
            out,
            "parse_balanced_ternary",
            &invalid,
            parse_balanced_ternary(&invalid),
        )?;
    }
    for digit in ["1", "z"] {
        let text = digit.repeat(130);
        row(
            out,
            "parse_negative_radix",
            &format!("{text}\t36"),
            parse_negative_radix(&text, 36),
        )?;
        row(
            out,
            "parse_radix",
            &format!("{text}\t36"),
            parse_radix(&text, 36),
        )?;
    }
    Ok(())
}

/// Build the complete table in a stable module order.
fn table(out: &mut impl Write) -> io::Result<()> {
    roman_rows(out)?;
    words_rows(out)?;
    radix_rows(out)?;
    blood_exact::rows(out)
}

/// Print tab-separated rows, with decimal integers and escaped text.
fn main() -> io::Result<()> {
    table(&mut io::stdout().lock())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reference_coverage_and_errors() -> io::Result<()> {
        let mut bytes = Vec::new();
        table(&mut bytes)?;
        let text = String::from_utf8(bytes).map_err(io::Error::other)?;
        for name in [
            "write_radix",
            "parse_radix",
            "write_negative_radix",
            "parse_negative_radix",
            "write_balanced_ternary",
            "parse_balanced_ternary",
            "write_roman",
            "parse_roman",
            "write_cardinal",
            "parse_cardinal",
            "write_ordinal",
            "write_ordinal_number",
        ] {
            assert!(
                text.lines()
                    .filter(|line| line.starts_with(&format!("{name}\t")))
                    .count()
                    >= 3
            );
        }
        for name in ["InvalidInput", "Length", "Overflow", "Write"] {
            assert!(
                text.lines()
                    .any(|line| line.starts_with(&format!("Error.{name}\t")))
            );
        }
        assert!(text.contains("write_ordinal_number\t340282366920938463463374607431768211455\t1024\t340282366920938463463374607431768211455th"));
        assert!(text.contains("write_roman\t1994\tMCMXCIV"));
        assert!(text.contains("parse_cardinal\tzero\t0"));
        assert!(!text.lines().any(|line| line.is_empty()));
        for line in text.lines() {
            let fields: Vec<_> = line.split('\t').collect();
            if blood_exact::is_exact_line(line) {
                continue;
            }
            if line.starts_with("Error.") {
                assert_eq!(fields.len(), 2);
            } else if line.starts_with("write_") && !line.starts_with("write_roman") {
                assert_eq!(
                    fields.len(),
                    if line.starts_with("write_radix") || line.starts_with("write_negative_radix") {
                        5
                    } else {
                        4
                    }
                );
            } else if line.starts_with("parse_radix") || line.starts_with("parse_negative_radix") {
                assert_eq!(fields.len(), 4);
            } else if line == "write_roman\t1\tReject\tWrite" {
                assert_eq!(fields.len(), 4);
            } else {
                assert_eq!(fields.len(), 3);
            }
        }
        assert_eq!(text_input("one\thundred\n"), "one\\thundred\\n");
        Ok(())
    }
}
