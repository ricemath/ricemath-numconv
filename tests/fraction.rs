//! The fraction functions against `tests/fixtures/fraction.tsv` (made by `tools/oracle/gen_fraction.py`).

use ricemath_numconv::Error;
use ricemath_numconv::fraction::{
    Rounding, best_fraction, best_fraction_exact, best_fraction_text, decimal_digits_needed,
    decimal_text_to_fraction, float_to_fraction_exact, fraction_to_decimal_text,
    is_terminating_decimal, nearest_fraction_error, nearest_fraction_of, parse_fraction,
    write_feet_inches, write_fraction, write_mixed,
};

/// The spacing in the binade of a finite reference value.
#[cfg(test)]
fn reference_ulp(reference: f64) -> f64 {
    let binade = f64::from_bits(reference.to_bits() & (0x7ff_u64 << 52));
    (binade * f64::EPSILON).max(f64::from_bits(1))
}

/// One fixture row: arguments, error kind, value, scale.
type Row = (Vec<&'static str>, &'static str, &'static str, &'static str);

fn rows(function: &str) -> Vec<Row> {
    let text = include_str!("fixtures/fraction.tsv");
    let found: Vec<Row> = text
        .lines()
        .skip(2)
        .filter_map(|line| {
            let c: Vec<&str> = line.split('\t').collect();
            (c[0] == function).then(|| (c[1].split(';').collect(), c[2], c[3], c[4]))
        })
        .collect();
    assert!(!found.is_empty(), "no fixture rows for {function}");
    found
}

fn pair(text: &str) -> (i128, u128) {
    let (n, d) = text.split_once('/').unwrap();
    (n.parse().unwrap(), d.parse().unwrap())
}

fn show(value: (i128, u128)) -> String {
    format!("{}/{}", value.0, value.1)
}

#[test]
fn decimal_text_is_exact() {
    for (args, _, value, _) in rows("decimal_text_to_fraction") {
        assert_eq!(
            decimal_text_to_fraction(args[0]),
            Ok(pair(value)),
            "{}",
            args[0]
        );
    }
}

#[test]
fn doubles_are_exact() {
    for (args, _, value, _) in rows("float_to_fraction_exact") {
        let x: f64 = args[0].parse().unwrap();
        assert_eq!(float_to_fraction_exact(x), Ok(pair(value)), "{}", args[0]);
    }
}

#[test]
fn best_fraction_is_nearest() {
    for (args, _, value, _) in rows("best_fraction") {
        let x: f64 = args[0].parse().unwrap();
        let limit: u64 = args[1].parse().unwrap();
        let got = show(best_fraction(x, limit).unwrap());
        let (n, d) = float_to_fraction_exact(x).unwrap();
        assert_eq!(best_fraction_exact(n, d, limit).map(show), Ok(got.clone()));
        assert!(
            value.split('|').any(|v| v == got),
            "{x} {limit}: {got} not in {value}"
        );
        assert!(pair(&got).1 <= u128::from(limit));
    }
}

#[test]
fn best_fraction_of_a_text_uses_the_decimal() {
    for (args, _, value, _) in rows("best_fraction_text") {
        let limit = args[1].parse().unwrap();
        assert_eq!(
            best_fraction_text(args[0], limit),
            Ok(pair(value)),
            "{}",
            args[0]
        );
    }
}

#[test]
fn a_tie_goes_to_the_smaller_denominator() {
    assert_eq!(best_fraction(0.5, 1), Ok((0, 1)));
    assert_eq!(best_fraction(-2.5, 1), Ok((-2, 1)));
}

#[test]
fn exact_nearest_fraction_errors_are_positive_zero() {
    for x in [-0.0, -0.75, -2.0, 0.0, 0.75, 2.0] {
        assert_eq!(nearest_fraction_error(x, 16).unwrap().to_bits(), 0);
    }
}

#[test]
fn nearest_multiples_replay() {
    for (args, _, value, _) in rows("nearest_fraction_of") {
        let x: f64 = args[0].parse().unwrap();
        let d: u64 = args[1].parse().unwrap();
        let (w, n, den) = nearest_fraction_of(x, d).unwrap();
        assert_eq!(format!("{w},{n},{den}"), value, "{x} {d}");
    }
    for (args, _, value, _) in rows("nearest_fraction_error") {
        let x: f64 = args[0].parse().unwrap();
        let want: f64 = value.parse().unwrap();
        let got = nearest_fraction_error(x, args[1].parse().unwrap()).unwrap();
        assert!(
            got.is_finite() && want.is_finite() && (got - want).abs() <= reference_ulp(want),
            "{x}: {got} {want}"
        );
    }
}

#[test]
fn tape_measure_text() {
    for (args, _, value, _) in rows("write_feet_inches") {
        let mut out = [0; 64];
        let x: f64 = args[0].parse().unwrap();
        let text = write_feet_inches(x, args[1].parse().unwrap(), &mut out).unwrap();
        assert_eq!(text, value, "{x}");
    }
}

#[test]
fn decimal_text_of_fractions() {
    for (args, _, value, scale) in rows("fraction_to_decimal_text") {
        let rounding = match args[3] {
            "half-even" => Rounding::HalfEven,
            "half-up" => Rounding::HalfUp,
            _ => Rounding::TowardZero,
        };
        let mut out = [0; 160];
        let got = fraction_to_decimal_text(
            args[0].parse().unwrap(),
            args[1].parse().unwrap(),
            args[2].parse().unwrap(),
            rounding,
            &mut out,
        );
        assert_eq!(got, Ok((value, scale == "exact")), "{args:?}");
    }
}

#[test]
fn mixed_numbers_write_and_parse() {
    for (args, _, value, _) in rows("write_mixed") {
        let mut out = [0; 64];
        let text = write_mixed(args[0].parse().unwrap(), args[1].parse().unwrap(), &mut out);
        assert_eq!(text, Ok(value));
    }
    for (args, error, value, _) in rows("parse_fraction") {
        if error.is_empty() {
            assert_eq!(parse_fraction(args[0]), Ok(pair(value)), "{:?}", args[0]);
        } else {
            assert!(parse_fraction(args[0]).is_err(), "{:?}", args[0]);
        }
    }
}

#[test]
fn round_trip_of_1000_pairs() {
    let mut state: u64 = 0x9E37_79B9_7F4A_7C15;
    let mut next = move || {
        state = state
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1_442_695_040_888_963_407);
        state >> 20
    };
    for _ in 0..1000 {
        let n = i128::from(next() % 2_000_001) - 1_000_000;
        let d = u128::from(next() % 5000) + 1;
        let (n, d) = {
            let g = (1..=d)
                .rev()
                .find(|g| n.unsigned_abs() % g == 0 && d % g == 0)
                .unwrap();
            (n / i128::try_from(g).unwrap(), d / g)
        };
        let mut out = [0; 80];
        let text = write_mixed(n, d, &mut out).unwrap();
        assert_eq!(parse_fraction(text), Ok((n, d)), "{text}");
        let mut out = [0; 80];
        let text = write_fraction(n, d, &mut out).unwrap();
        assert_eq!(parse_fraction(text), Ok((n, d)), "{text}");
    }
}

#[test]
fn terminating_decimals() {
    for (args, _, value, _) in rows("is_terminating_decimal") {
        assert_eq!(
            is_terminating_decimal(args[0].parse().unwrap()),
            value == "true"
        );
    }
    for (args, _, value, _) in rows("decimal_digits_needed") {
        assert_eq!(
            decimal_digits_needed(args[0].parse().unwrap()),
            Ok(value.parse().unwrap())
        );
    }
    assert!(decimal_digits_needed(3).is_err());
    assert!(decimal_digits_needed(0).is_err());
    assert!(!is_terminating_decimal(0));
}

#[test]
fn invalid_inputs_give_errors() {
    let mut out = [0; 200];
    assert!(best_fraction(0.5, 0).is_err());
    assert!(best_fraction_exact(1, 0, 5).is_err());
    assert!(best_fraction_text("0.5", 0).is_err());
    assert!(best_fraction(f64::NAN, 5).is_err());
    assert!(nearest_fraction_of(1.0, 0).is_err());
    assert!(nearest_fraction_of(f64::INFINITY, 4).is_err());
    assert!(write_feet_inches(1.0, 0, &mut out).is_err());
    assert!(float_to_fraction_exact(f64::NAN).is_err());
    assert!(float_to_fraction_exact(f64::NEG_INFINITY).is_err());
    assert!(matches!(
        float_to_fraction_exact(1e300),
        Err(Error::Overflow { .. })
    ));
    assert!(matches!(
        float_to_fraction_exact(1e-300),
        Err(Error::Overflow { .. })
    ));
    assert!(matches!(
        decimal_text_to_fraction("1e40"),
        Err(Error::Overflow { .. })
    ));
    for bad in ["", ".", "e5", "1e", "1.2.3", "abc", "--1", "1e+", " 1"] {
        assert!(decimal_text_to_fraction(bad).is_err(), "{bad}");
    }
    assert!(write_mixed(1, 0, &mut out).is_err());
    more_invalid_inputs();
}

fn more_invalid_inputs() {
    let mut out = [0; 200];
    assert!(write_fraction(1, 0, &mut out).is_err());
    assert!(fraction_to_decimal_text(1, 0, 2, Rounding::HalfUp, &mut out).is_err());
    assert!(fraction_to_decimal_text(1, 3, 101, Rounding::HalfUp, &mut out).is_err());
    assert!(fraction_to_decimal_text(1, 3, 100, Rounding::HalfUp, &mut out).is_ok());
}

#[test]
fn a_short_buffer_leaves_out_unchanged() {
    let mut out = [b'x'; 3];
    assert!(matches!(
        write_mixed(37, 16, &mut out),
        Err(Error::Length { .. })
    ));
    assert_eq!(out, [b'x'; 3]);
}

#[test]
fn feet_carry_and_examples_of_the_task() {
    let mut out = [0; 64];
    assert_eq!(write_feet_inches(23.99, 16, &mut out), Ok("2' 0\""));
    assert_eq!(best_fraction(core::f64::consts::PI, 10), Ok((22, 7)));
    assert_eq!(
        float_to_fraction_exact(0.1),
        Ok((3_602_879_701_896_397, 1_u128 << 55))
    );
    assert_eq!(parse_fraction("2\u{BD}"), Ok((5, 2)));
}

/// Maps a double to an integer that increases with the value, so the difference counts ulps.
#[cfg(test)]
fn ordered(value: f64) -> u64 {
    let bits = value.to_bits();
    if value.is_sign_negative() {
        !bits
    } else {
        bits | (1_u64 << 63)
    }
}

#[test]
fn nearest_error_is_within_one_ulp_of_the_exact_value() {
    let example = nearest_fraction_error(0.3333, 1_000_000_000_000).unwrap();
    let want = -1.483_257_960_899_209e-17;
    assert!(ordered(example).abs_diff(ordered(want)) <= 1, "{example}");
    let mut checked = 0;
    for (args, _, value, _) in rows("nearest_fraction_error") {
        let x: f64 = args[0].parse().unwrap();
        let d: u64 = args[1].parse().unwrap();
        let want: f64 = value.parse().unwrap();
        let got = nearest_fraction_error(x, d).unwrap();
        assert!(
            ordered(got).abs_diff(ordered(want)) <= 1,
            "{x} {d}: {got:e} {want:e}"
        );
        checked += 1;
    }
    assert!(checked >= 300, "only {checked} cases");
}
