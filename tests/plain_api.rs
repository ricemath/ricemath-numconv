//! The plain calls and their results do not change: `tests/data/plain_api.tsv` has each call and its result.
//! `{:?}` of a float is the shortest text that gives the same bits. The gate runs this test on each processor
//! that it uses, so the file also proves the same bits on each. After a wanted change run it with `WRITE_PINS=1`.

use core::fmt::Debug;
use ricemath_numconv::roman::{parse_roman, write_roman};
use ricemath_numconv::*;
use std::collections::BTreeMap;

/// The call as text, and its result. A buffer that the call fills is a part of the result.
macro_rules! pins {
    ($($call:expr;)+) => { [$((stringify!($call), text(&$call))),+] };
}

fn text(value: &impl Debug) -> String {
    format!("{value:?}")
}

/// Runs a call that fills `out` (a buffer of 80 bytes), and gives the text that it wrote.
fn buf<R>(call: impl FnOnce(&mut [u8]) -> Result<R, Error>) -> Result<R, Error> {
    call(&mut [0_u8; 80])
}

fn words(call: impl FnOnce(&mut [u8]) -> Result<&str, Error>) -> Result<String, Error> {
    let mut out = [0_u8; 160];
    call(&mut out).map(ToString::to_string)
}

fn roman_text(value: u16) -> Result<String, Error> {
    let mut out = String::new();
    write_roman(value, &mut out).map(|()| out)
}

fn table(text: &str) -> BTreeMap<String, String> {
    text.lines()
        .filter_map(|line| line.split_once('\t'))
        .map(|(call, result)| (call.to_string(), result.to_string()))
        .collect()
}

/// The calls of `old` that are absent or have another result in `new`. A new call is not a change.
fn changes(old: &str, new: &str) -> Vec<String> {
    let new = table(new);
    table(old)
        .into_iter()
        .filter(|(call, result)| new.get(call) != Some(result))
        .map(|(call, result)| format!("{call}: was {result}, is {:?}", new.get(&call)))
        .collect()
}

fn roman_and_words_calls() -> Vec<(&'static str, String)> {
    pins! {
        roman_text(1994);
        roman_text(3888);
        roman_text(4);
        roman_text(0);
        roman_text(4000);
        parse_roman("MCMXCIV");
        parse_roman("mcmxciv");
        parse_roman("IIII");
        parse_roman("");
        write_cardinal_text(0);
        write_cardinal_text(-1_234_567);
        write_cardinal_text(9_007_199_254_740_993);
        write_cardinal_text(i128::MAX);
        write_cardinal_text(i128::MIN);
        write_ordinal_text(1);
        write_ordinal_text(112);
        write_ordinal_text(1_000_021);
        write_ordinal_text(u128::MAX);
        words(|out| write_ordinal_number(21, out));
        words(|out| write_ordinal_number(11_013, out));
        words(|out| write_ordinal_number(u128::MAX, out));
        parse_cardinal("minus four hundred twelve thousand five hundred six");
        parse_cardinal("one hundred and one");
        parse_cardinal("zero");
        parse_cardinal("seventy-seven");
        parse_cardinal("");
    }
    .to_vec()
}

fn write_cardinal_text(value: i128) -> Result<String, Error> {
    words(|out| write_cardinal(value, out))
}

fn write_ordinal_text(value: u128) -> Result<String, Error> {
    words(|out| write_ordinal(value, out))
}

fn radix_calls() -> Vec<(&'static str, String)> {
    pins! {
        words(|out| write_radix(255, 16, out));
        words(|out| write_radix(-123_456_789, 36, out));
        words(|out| write_radix(i128::MIN, 2, out));
        words(|out| write_radix(i128::MAX, 7, out));
        words(|out| write_radix(10, 1, out));
        words(|out| write_radix(10, 37, out));
        parse_radix("ff", 16);
        parse_radix("-zz", 36);
        parse_radix("12", 2);
        parse_radix("170141183460469231731687303715884105727", 10);
        parse_radix("170141183460469231731687303715884105728", 10);
        words(|out| write_negative_radix(-13, 2, out));
        words(|out| write_negative_radix(1_000_003, 10, out));
        words(|out| write_negative_radix(i128::MIN, 3, out));
        words(|out| write_negative_radix(5, 1, out));
        parse_negative_radix("11101", 2);
        parse_negative_radix("1900", 10);
        parse_negative_radix("2", 2);
        words(|out| write_balanced_ternary(0, out));
        words(|out| write_balanced_ternary(-1_000_001, out));
        words(|out| write_balanced_ternary(i128::MAX, out));
        words(|out| write_balanced_ternary(i128::MIN, out));
        parse_balanced_ternary("+-0+");
        parse_balanced_ternary("-");
        parse_balanced_ternary("+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++");
        parse_balanced_ternary("2");
    }
    .to_vec()
}

fn fraction_calls() -> Vec<(&'static str, String)> {
    pins! {
        decimal_text_to_fraction("3.14159");
        decimal_text_to_fraction("-0.0625");
        decimal_text_to_fraction("1e-3");
        decimal_text_to_fraction("1e60");
        decimal_text_to_fraction("abc");
        float_to_fraction_exact(0.1);
        float_to_fraction_exact(-2.718_281_828_459_045);
        float_to_fraction_exact(1.0e-300);
        float_to_fraction_exact(f64::NAN);
        best_fraction(core::f64::consts::PI, 1000);
        best_fraction(-0.333_333_333_3, 50);
        best_fraction(0.142_857_142_857_142_85, 10);
        best_fraction(1.0e15 + 0.3, 7);
        best_fraction(1.5, 0);
        best_fraction_exact(355, 113, 10);
        best_fraction_exact(-1_234_567, 7_654_321, 1000);
        best_fraction_exact(1, 0, 10);
        best_fraction_text("2.718281828", 100);
        best_fraction_text("-0.4142135623", 29);
        best_fraction_text("x", 5);
        nearest_fraction_of(5.382_1, 16);
        nearest_fraction_of(-7.904_7, 32);
        nearest_fraction_of(0.499_9, 2);
        nearest_fraction_of(1.0e30, 16);
        nearest_fraction_error(5.382_1, 16);
        nearest_fraction_error(-7.904_7, 32);
        nearest_fraction_error(0.3, 3);
        nearest_fraction_error(f64::INFINITY, 8);
        words(|out| write_mixed(22, 7, out));
        words(|out| write_mixed(-355, 113, out));
        words(|out| write_mixed(6, 3, out));
        words(|out| write_mixed(1, 0, out));
        words(|out| write_fraction(-22, 7, out));
        words(|out| write_fraction(i128::MIN, 3, out));
        words(|out| write_fraction(5, 1, out));
        parse_fraction("-22/7");
        parse_fraction("3 1/8");
        parse_fraction("1/0");
        parse_fraction("2.5");
        is_terminating_decimal(80);
        is_terminating_decimal(7);
        is_terminating_decimal(1);
        is_terminating_decimal(0);
        decimal_digits_needed(1024);
        decimal_digits_needed(7);
        decimal_digits_needed(5u128.pow(40) * 2);
        buf(|out| fraction_to_decimal_text(22, 7, 6, Rounding::HalfEven, out).map(|(t, b)| (t.to_string(), b)));
        buf(|out| fraction_to_decimal_text(5, 2, 0, Rounding::HalfEven, out).map(|(t, b)| (t.to_string(), b)));
        buf(|out| fraction_to_decimal_text(5, 2, 0, Rounding::HalfUp, out).map(|(t, b)| (t.to_string(), b)));
        buf(|out| fraction_to_decimal_text(-2, 3, 4, Rounding::TowardZero, out).map(|(t, b)| (t.to_string(), b)));
        buf(|out| fraction_to_decimal_text(1, 0, 4, Rounding::HalfUp, out).map(|(t, b)| (t.to_string(), b)));
        words(|out| write_feet_inches(75.4375, 16, out));
        words(|out| write_feet_inches(-5.3, 8, out));
        words(|out| write_feet_inches(11.999, 16, out));
        words(|out| write_feet_inches(1.0e30, 16, out));
    }
    .to_vec()
}

fn calls() -> String {
    let mut out = String::new();
    for (call, result) in [roman_and_words_calls(), radix_calls(), fraction_calls()].concat() {
        let call: Vec<&str> = call.split_whitespace().collect();
        out += &(call.join(" ") + "\t" + &result + "\n");
    }
    out
}

#[test]
fn the_plain_calls_and_their_bits_are_unchanged() {
    let path = concat!(env!("CARGO_MANIFEST_DIR"), "/tests/data/plain_api.tsv");
    if std::env::var_os("WRITE_PINS").is_some() {
        std::fs::write(path, calls()).unwrap();
    }
    let changed = changes(&std::fs::read_to_string(path).unwrap(), &calls());
    assert!(changed.is_empty(), "{}", changed.join("\n"));
}

#[test]
fn a_changed_or_absent_call_is_named() {
    assert_eq!(
        changes("f(1.0)\t2.0\n", "f(1.0)\t2.0\ng(1.0)\t3.0\n"),
        [""; 0]
    );
    for new in ["f(1.0)\t2.0000000000000004\n", ""] {
        assert!(changes("f(1.0)\t2.0\n", new)[0].starts_with("f(1.0): was 2.0"));
    }
}
