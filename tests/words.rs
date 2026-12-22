//! English word output and buffer rules.

#[cfg(test)]
mod common;

use ricemath_numconv::{Error, write_cardinal, write_ordinal, write_ordinal_number};

#[test]
fn every_word_fixture_agrees() {
    let mut out = [0_u8; 1024];
    for row in common::rows("cardinal") {
        assert_eq!(
            write_cardinal(row.args[0].parse().unwrap(), &mut out).unwrap(),
            row.value
        );
    }
    for row in common::rows("ordinal") {
        assert_eq!(
            write_ordinal(row.args[0].parse().unwrap(), &mut out).unwrap(),
            row.value
        );
    }
    for row in common::rows("ordinal_number") {
        assert_eq!(
            write_ordinal_number(row.args[0].parse().unwrap(), &mut out).unwrap(),
            row.value
        );
    }
}

#[cfg(test)]
fn check_spacing(text: &str) {
    assert!(!text.is_empty());
    assert_eq!(text, text.trim());
    assert!(!text.contains("  "));
    assert!(!text.contains(" and "));
    assert!(!text.ends_with('-'));
}

#[test]
fn full_width_values_have_clean_spacing() {
    let mut out = [0_u8; 1024];
    let mut value = u128::MAX;
    for _ in 0..4096 {
        check_spacing(write_ordinal(value, &mut out).unwrap());
        check_spacing(write_ordinal_number(value, &mut out).unwrap());
        let signed = i128::from_le_bytes(value.to_le_bytes());
        let positive = write_cardinal(signed, &mut out).unwrap().to_owned();
        check_spacing(&positive);
        if let Some(negative) = signed.checked_neg() {
            let other = write_cardinal(negative, &mut out).unwrap();
            if signed > 0 {
                assert_eq!(other, format!("minus {positive}"));
            }
        }
        value = value
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1);
    }
    check_spacing(write_cardinal(i128::MIN, &mut out).unwrap());
    check_spacing(write_cardinal(i128::MAX, &mut out).unwrap());
}

#[cfg(test)]
fn check_buffers(value: u128, writer: fn(u128, &mut [u8]) -> Result<&str, Error>) {
    let mut full = [0_u8; 1024];
    let expected = writer(value, &mut full).unwrap().to_owned();
    for length in 0..expected.len() {
        let mut short = vec![0xa5; length];
        assert_eq!(
            writer(value, &mut short),
            Err(Error::Length {
                name: "out",
                expected: expected.len(),
                found: length,
            })
        );
        assert!(short.iter().all(|&byte| byte == 0xa5));
    }
    let mut exact = vec![0; expected.len()];
    assert_eq!(writer(value, &mut exact).unwrap(), expected);
    let mut extra = vec![0xa5; expected.len() + 3];
    assert_eq!(writer(value, &mut extra).unwrap(), expected);
    assert!(extra[expected.len()..].iter().all(|&byte| byte == 0xa5));
}

#[test]
fn short_buffers_name_out_and_stay_unchanged() {
    for value in [0, 1, 21, 100, 1000, 1001, u128::MAX] {
        check_buffers(value, write_ordinal);
        check_buffers(value, write_ordinal_number);
    }
    for value in [0, -1, 21, i128::MIN, i128::MAX] {
        let mut full = [0_u8; 1024];
        let expected = write_cardinal(value, &mut full).unwrap().to_owned();
        for length in 0..=expected.len() {
            let mut out = vec![0xa5; length];
            if length < expected.len() {
                assert_eq!(
                    write_cardinal(value, &mut out),
                    Err(Error::Length {
                        name: "out",
                        expected: expected.len(),
                        found: length,
                    })
                );
                assert!(out.iter().all(|&byte| byte == 0xa5));
            } else {
                assert_eq!(write_cardinal(value, &mut out).unwrap(), expected);
            }
        }
    }
}
