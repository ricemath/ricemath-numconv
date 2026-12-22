//! The seed functions against the fixtures.

#[cfg(test)]
mod common;

use ricemath_numconv::roman::{parse_roman, write_roman};

#[test]
fn every_numeral_replays_in_both_directions() {
    let rows = common::rows("roman");
    assert_eq!(rows.len(), 3999);
    for r in rows {
        let value: u16 = r.args[0].parse().unwrap();
        let mut out = String::new();
        write_roman(value, &mut out).unwrap();
        assert_eq!(out, r.value);
        assert_eq!(parse_roman(r.value), Ok(value));
    }
}

#[test]
fn input_rules() {
    for r in common::rows("parse_roman") {
        assert_eq!(r.error, "invalid");
        assert!(parse_roman(r.args[0]).is_err(), "{}", r.args[0]);
    }
    assert!(write_roman(0, &mut String::new()).is_err());
    assert!(write_roman(4000, &mut String::new()).is_err());
    assert!(parse_roman(&"M".repeat(70_000)).is_err());
}
