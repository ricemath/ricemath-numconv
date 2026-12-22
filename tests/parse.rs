//! Strict English cardinal parsing and signed bounds.

#[cfg(test)]
mod common;

use ricemath_numconv::{Error, parse_cardinal, write_cardinal, write_ordinal};

#[test]
fn every_cardinal_fixture_agrees() {
    let mut out = [0; 1024];
    for row in common::rows("cardinal") {
        let value = row.args[0].parse().unwrap();
        assert_eq!(write_cardinal(value, &mut out).unwrap(), row.value);
        assert_eq!(parse_cardinal(row.value), Ok(value));
    }
    for row in common::rows("parse_cardinal") {
        assert_eq!(row.error, "invalid");
        assert!(matches!(
            parse_cardinal(row.args[0]),
            Err(Error::InvalidInput { name: "text", reason }) if !reason.is_empty()
        ));
    }
}

#[cfg(test)]
fn round_trip(value: i128) {
    let mut out = [0; 1024];
    let text = write_cardinal(value, &mut out).unwrap();
    assert_eq!(parse_cardinal(text), Ok(value), "{text}");
}

#[test]
fn parse_of_write_preserves_samples() {
    for value in -10_000..=10_000 {
        round_trip(value);
    }
    let mut value = u128::MAX;
    for _ in 0..4096 {
        round_trip(i128::from_le_bytes(value.to_le_bytes()));
        value = value
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1);
    }
    let mut scale = 1_i128;
    for _ in 0..=38 {
        for value in [scale - 1, scale, scale + 1] {
            round_trip(value);
            round_trip(-value);
        }
        scale = scale.checked_mul(10).unwrap_or(scale);
    }
    round_trip(i128::MIN);
    round_trip(i128::MAX);
}

#[test]
fn broken_rules_name_text() {
    for text in [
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
    ] {
        let error = parse_cardinal(text).unwrap_err();
        assert!(
            matches!(error, Error::InvalidInput { name: "text", reason } if !reason.is_empty()),
            "{text}: {error}"
        );
        assert!(error.to_string().starts_with("text:"));
    }
}

#[test]
fn signed_overflow_is_checked() {
    let mut out = [0; 1024];
    for magnitude in [
        i128::MAX.unsigned_abs() + 1,
        i128::MAX.unsigned_abs() + 2,
        u128::MAX,
    ] {
        // Restore the final cardinal word from the ordinal writer.
        let ordinal = write_ordinal(magnitude, &mut out).unwrap();
        let cardinal = [("eighth", "eight"), ("ninth", "nine"), ("fifth", "five")]
            .into_iter()
            .find_map(|(suffix, word)| {
                ordinal
                    .strip_suffix(suffix)
                    .map(|prefix| format!("{prefix}{word}"))
            })
            .unwrap();
        assert_eq!(
            parse_cardinal(&cardinal),
            Err(Error::Overflow {
                function: "parse_cardinal"
            })
        );
        let negative = format!("minus {cardinal}");
        if magnitude == i128::MIN.unsigned_abs() {
            assert_eq!(parse_cardinal(&negative), Ok(i128::MIN));
        } else {
            assert_eq!(
                parse_cardinal(&negative),
                Err(Error::Overflow {
                    function: "parse_cardinal"
                })
            );
        }
    }
    assert_eq!(
        parse_cardinal("nine hundred ninety-nine undecillion"),
        Err(Error::Overflow {
            function: "parse_cardinal"
        })
    );
}

#[test]
fn arbitrary_text_is_rejected_or_canonical() {
    let vocabulary = [
        "zero",
        "one",
        "nine",
        "ten",
        "nineteen",
        "twenty",
        "twenty-one",
        "ninety-nine",
        "hundred",
        "thousand",
        "million",
        "undecillion",
        "minus",
        "and",
        "",
        "One",
        "💯",
        "one\ttwo",
        "one\0",
        "one-two",
        "twenty-ten",
    ];
    let mut state = 17_usize;
    let mut out = [0; 1024];
    for length in 0..64 {
        for _ in 0..64 {
            let mut text = String::new();
            for position in 0..length {
                state = state.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
                if position != 0 {
                    text.push(' ');
                }
                text.push_str(vocabulary[state % vocabulary.len()]);
            }
            if let Ok(value) = parse_cardinal(&text) {
                assert_eq!(write_cardinal(value, &mut out).unwrap(), text);
            }
        }
    }
    for character in (0..=0x10_ffff).step_by(257).filter_map(char::from_u32) {
        let text = format!("one{character}hundred");
        assert!(parse_cardinal(&text).is_err());
    }
    assert!(parse_cardinal(&"one ".repeat(100_000)).is_err());
}
