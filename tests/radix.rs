//! Radix fixture replay and arithmetic properties.

#[cfg(test)]
mod common;

use ricemath_numconv::{
    Error, parse_balanced_ternary, parse_negative_radix, parse_radix, write_balanced_ternary,
    write_negative_radix, write_radix,
};

#[test]
fn every_radix_fixture_agrees() {
    for function in ["radix", "negative_radix", "balanced_ternary"] {
        for row in common::rows(function) {
            let value = row.args[0].parse::<i128>().unwrap();
            let mut out = [0; 129];
            let (text, parsed) = match function {
                "radix" => {
                    let base = row.args[1].parse().unwrap();
                    (
                        write_radix(value, base, &mut out),
                        parse_radix(row.value, base),
                    )
                }
                "negative_radix" => {
                    let base = row.args[1].parse().unwrap();
                    (
                        write_negative_radix(value, base, &mut out),
                        parse_negative_radix(row.value, base),
                    )
                }
                _ => (
                    write_balanced_ternary(value, &mut out),
                    parse_balanced_ternary(row.value),
                ),
            };
            assert_eq!(text, Ok(row.value));
            assert_eq!(parsed, Ok(value));
        }
    }
}

#[cfg(test)]
fn round_trip(value: i128) {
    let mut out = [0; 129];
    for base in 2..=36 {
        let text = write_radix(value, base, &mut out).unwrap();
        assert_eq!(parse_radix(text, base), Ok(value));
        assert_eq!(parse_radix(&text.to_ascii_uppercase(), base), Ok(value));
        let text = write_negative_radix(value, base, &mut out).unwrap();
        assert_eq!(parse_negative_radix(text, base), Ok(value));
        assert_eq!(
            parse_negative_radix(&text.to_ascii_uppercase(), base),
            Ok(value)
        );
        assert!(!text.starts_with('0') || text == "0");
    }
    let text = write_balanced_ternary(value, &mut out).unwrap();
    assert_eq!(parse_balanced_ternary(text), Ok(value));
}

#[test]
fn all_bases_round_trip_full_width_values() {
    for value in [i128::MIN, i128::MIN + 1, i128::MAX, i128::MAX - 1, 0, 1, -1] {
        round_trip(value);
    }
    let mut state = 17_i128;
    for value in -256..=256 {
        round_trip(value);
        state = state
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1);
        round_trip(state);
    }
    for shift in 0..127 {
        let value = 1_i128 << shift;
        for offset in -1..=1 {
            round_trip(value + offset);
            round_trip(-value + offset);
        }
    }
}

#[test]
fn invalid_inputs_name_the_argument() {
    let mut out = [42; 129];
    for base in [0, 1, 37, u32::MAX] {
        for error in [
            write_radix(1, base, &mut out).unwrap_err(),
            write_negative_radix(1, base, &mut out).unwrap_err(),
            parse_radix("1", base).unwrap_err(),
            parse_negative_radix("1", base).unwrap_err(),
        ] {
            assert!(matches!(error, Error::InvalidInput { name: "base", .. }));
        }
        assert_eq!(out, [42; 129]);
    }
    for text in ["", "-", "+1", " 1", "1 ", "1_0", "é", "2", "--1", "1\n"] {
        assert!(matches!(
            parse_radix(text, 2),
            Err(Error::InvalidInput { name: "text", .. })
        ));
    }
    for text in ["", "-1", "+1", " 1", "1_0", "é", "2"] {
        assert!(matches!(
            parse_negative_radix(text, 2),
            Err(Error::InvalidInput { name: "text", .. })
        ));
    }
    for text in ["", "1", "2", " +", "+ ", "é", "_", "\n"] {
        assert!(matches!(
            parse_balanced_ternary(text),
            Err(Error::InvalidInput { name: "text", .. })
        ));
    }
}

#[test]
fn short_buffers_stay_unchanged() {
    for value in [i128::MIN, i128::MAX, 0, -1, 1] {
        let mut full = [0; 129];
        for base in 2..=36 {
            let length = write_radix(value, base, &mut full).unwrap().len();
            for size in 0..length {
                let mut out = [42; 129];
                assert_eq!(
                    write_radix(value, base, &mut out[..size]),
                    Err(Error::Length {
                        name: "out",
                        expected: length,
                        found: size
                    })
                );
                assert_eq!(out, [42; 129]);
            }
            let length = write_negative_radix(value, base, &mut full).unwrap().len();
            for size in 0..length {
                let mut out = [42; 129];
                assert_eq!(
                    write_negative_radix(value, base, &mut out[..size]),
                    Err(Error::Length {
                        name: "out",
                        expected: length,
                        found: size
                    })
                );
                assert_eq!(out, [42; 129]);
            }
        }
        let length = write_balanced_ternary(value, &mut full).unwrap().len();
        for size in 0..length {
            let mut out = [42; 129];
            assert_eq!(
                write_balanced_ternary(value, &mut out[..size]),
                Err(Error::Length {
                    name: "out",
                    expected: length,
                    found: size
                })
            );
            assert_eq!(out, [42; 129]);
        }
    }
}

#[test]
fn overflow_and_boundary_cancellation() {
    let above = (i128::MAX as u128 + 1).to_string();
    assert!(matches!(
        parse_radix(&above, 10),
        Err(Error::Overflow { .. })
    ));
    assert_eq!(parse_radix(&format!("-{above}"), 10), Ok(i128::MIN));
    let below = format!("-{}", i128::MIN.unsigned_abs() + 1);
    assert!(matches!(
        parse_radix(&below, 10),
        Err(Error::Overflow { .. })
    ));
    for text in ["1".repeat(130), "z".repeat(130)] {
        assert!(matches!(
            parse_negative_radix(&text, 36),
            Err(Error::Overflow { .. })
        ));
        assert!(matches!(
            parse_radix(&text, 36),
            Err(Error::Overflow { .. })
        ));
    }
    for digit in ['+', '-'] {
        assert!(matches!(
            parse_balanced_ternary(&digit.to_string().repeat(100)),
            Err(Error::Overflow { .. })
        ));
    }
    assert_eq!(parse_radix("0001", 2), Ok(1));
    assert_eq!(parse_negative_radix("0001", 2), Ok(1));
    assert_eq!(parse_balanced_ternary("00+"), Ok(1));
}
