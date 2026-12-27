//! SVERIF checks: fresh oracle points (`tests/sverif/generated/fresh_points.tsv`, made by
//! `tools/sverif/fresh_points.py`), edges, error variants and properties of `docs/sverif/dod.md`.

#[cfg(test)]
mod common;

use ricemath_numconv::Error;
use ricemath_numconv::fraction::{
    Rounding, best_fraction, best_fraction_exact, best_fraction_text, decimal_digits_needed,
    decimal_text_to_fraction, float_to_fraction_exact, fraction_to_decimal_text,
    is_terminating_decimal, nearest_fraction_error, nearest_fraction_of, parse_fraction,
    write_feet_inches, write_fraction, write_mixed,
};
use ricemath_numconv::parse::parse_cardinal;
use ricemath_numconv::radix::{
    parse_balanced_ternary, parse_negative_radix, parse_radix, write_balanced_ternary,
    write_negative_radix, write_radix,
};
use ricemath_numconv::roman::{parse_roman, write_roman};
use ricemath_numconv::words::{write_cardinal, write_ordinal, write_ordinal_number};

/// The spacing in the binade of a finite reference value.
#[cfg(test)]
fn reference_ulp(reference: f64) -> f64 {
    let binade = f64::from_bits(reference.to_bits() & (0x7ff_u64 << 52));
    (binade * f64::EPSILON).max(f64::from_bits(1))
}

#[test]
fn reference_ulp_uses_binade_spacing() {
    for reference in [
        0.0,
        -0.0,
        f64::from_bits(1),
        f64::MIN_POSITIVE,
        1.0,
        1.5,
        -1.5,
        f64::MAX,
    ] {
        let magnitude = reference.abs();
        let expected = if magnitude.to_bits() == f64::MAX.to_bits() {
            magnitude - f64::from_bits(magnitude.to_bits() - 1)
        } else {
            f64::from_bits(magnitude.to_bits() + 1) - magnitude
        };
        assert_eq!(
            reference_ulp(reference).to_bits(),
            expected.to_bits(),
            "{reference}"
        );
    }
}

/// The fresh rows of one function: (arguments, oracle value).
#[cfg(test)]
fn fresh(function: &str) -> Vec<(Vec<&'static str>, &'static str)> {
    let text = include_str!("sverif/generated/fresh_points.tsv");
    let found: Vec<_> = text
        .lines()
        .skip(2)
        .filter_map(|line| {
            let c: Vec<&str> = line.split('\t').collect();
            (c[0] == function).then(|| (c[1].split(';').collect(), c[2]))
        })
        .collect();
    assert!(!found.is_empty(), "no fresh rows for {function}");
    found
}

#[cfg(test)]
fn fraction_text(f: (i128, u128)) -> String {
    format!("{}/{}", f.0, f.1)
}

#[cfg(test)]
fn rounding(name: &str) -> Rounding {
    match name {
        "half-even" => Rounding::HalfEven,
        "half-up" => Rounding::HalfUp,
        _ => Rounding::TowardZero,
    }
}

/// The text of a write function in a big buffer.
#[cfg(test)]
fn big<F: Fn(&mut [u8]) -> Result<&str, Error>>(f: F) -> String {
    let mut out = [0u8; 1000];
    f(&mut out).unwrap().to_owned()
}

#[test]
fn fresh_points_are_not_fixtures() {
    let fixtures = [
        include_str!("fixtures/values.tsv"),
        include_str!("fixtures/fraction.tsv"),
    ];
    let mut old = std::collections::HashSet::new();
    for line in fixtures.iter().flat_map(|t| t.lines().skip(2)) {
        let c: Vec<&str> = line.split('\t').collect();
        old.insert((c[0], c[1]));
    }
    let fresh = include_str!("sverif/generated/fresh_points.tsv");
    assert!(fresh.starts_with("# generator: tools/sverif/fresh_points.py "));
    assert!(fresh.lines().next().unwrap().contains(" mpmath "));
    let mut count = 0;
    for line in fresh.lines().skip(2) {
        let c: Vec<&str> = line.split('\t').collect();
        assert!(!old.contains(&(c[0], c[1])), "{line}");
        count += 1;
    }
    assert!(count > 100);
    assert_eq!(common::rows("roman").len(), 3999);
}

#[test]
fn fresh_rows_per_function_at_least_50() {
    // D5.18: each function name of the fresh file has at least 50 rows (roman_text covers
    // write_roman and parse_roman; the 3999 roman fixtures leave no other fresh roman value).
    let names = [
        "roman_text",
        "cardinal",
        "ordinal",
        "ordinal_number",
        "radix",
        "negative_radix",
        "balanced_ternary",
        "decimal_text_to_fraction",
        "float_to_fraction_exact",
        "best_fraction",
        "best_fraction_exact",
        "best_fraction_text",
        "nearest_fraction_of",
        "nearest_fraction_error",
        "write_mixed",
        "write_fraction",
        "parse_fraction",
        "is_terminating_decimal",
        "decimal_digits_needed",
        "fraction_to_decimal_text",
        "write_feet_inches",
    ];
    for name in names {
        assert!(fresh(name).len() >= 50, "{name}: {}", fresh(name).len());
    }
}

#[test]
fn fresh_roman_text() {
    for (a, want) in fresh("roman_text") {
        let n: u16 = want.parse().unwrap();
        let mut out = String::new();
        write_roman(n, &mut out).unwrap();
        assert_eq!(out, a[0]);
        assert_eq!(parse_roman(a[0]), Ok(n));
    }
}

#[test]
fn fresh_words() {
    let mut out = [0u8; 1000];
    for (a, want) in fresh("cardinal") {
        assert_eq!(write_cardinal(a[0].parse().unwrap(), &mut out), Ok(want));
        assert_eq!(parse_cardinal(want), Ok(a[0].parse().unwrap()), "{want}");
    }
    for (a, want) in fresh("ordinal") {
        assert_eq!(write_ordinal(a[0].parse().unwrap(), &mut out), Ok(want));
    }
    for (a, want) in fresh("ordinal_number") {
        assert_eq!(
            write_ordinal_number(a[0].parse().unwrap(), &mut out),
            Ok(want)
        );
    }
}

#[test]
fn fresh_radix() {
    let mut out = [0u8; 1000];
    for (a, want) in fresh("radix") {
        let (v, b): (i128, u32) = (a[0].parse().unwrap(), a[1].parse().unwrap());
        assert_eq!(write_radix(v, b, &mut out), Ok(want));
        assert_eq!(parse_radix(want, b), Ok(v));
    }
    for (a, want) in fresh("negative_radix") {
        let (v, b): (i128, u32) = (a[0].parse().unwrap(), a[1].parse().unwrap());
        assert_eq!(write_negative_radix(v, b, &mut out), Ok(want));
        assert_eq!(parse_negative_radix(want, b), Ok(v));
    }
    for (a, want) in fresh("balanced_ternary") {
        let v: i128 = a[0].parse().unwrap();
        assert_eq!(write_balanced_ternary(v, &mut out), Ok(want));
        assert_eq!(parse_balanced_ternary(want), Ok(v));
    }
}

#[test]
fn fresh_fractions_exact() {
    let mut out = [0u8; 1000];
    for (a, want) in fresh("decimal_text_to_fraction") {
        assert_eq!(
            decimal_text_to_fraction(a[0]).map(fraction_text).as_deref(),
            Ok(want)
        );
    }
    for (a, want) in fresh("float_to_fraction_exact") {
        let x: f64 = a[0].parse().unwrap();
        assert_eq!(
            float_to_fraction_exact(x).map(fraction_text).as_deref(),
            Ok(want)
        );
    }
    for (a, want) in fresh("best_fraction") {
        let x: f64 = a[0].parse().unwrap();
        let got = fraction_text(best_fraction(x, a[1].parse().unwrap()).unwrap());
        assert!(want.split('|').any(|w| w == got), "{a:?}: {got} {want}");
    }
    for (a, want) in fresh("write_mixed") {
        let (n, d) = (a[0].parse().unwrap(), a[1].parse().unwrap());
        assert_eq!(write_mixed(n, d, &mut out), Ok(want));
    }
    for (a, want) in fresh("write_fraction") {
        let (n, d) = (a[0].parse().unwrap(), a[1].parse().unwrap());
        assert_eq!(write_fraction(n, d, &mut out), Ok(want));
    }
    for (a, want) in fresh("parse_fraction") {
        assert_eq!(parse_fraction(a[0]).map(fraction_text).as_deref(), Ok(want));
    }
    for (a, want) in fresh("is_terminating_decimal") {
        assert_eq!(
            is_terminating_decimal(a[0].parse().unwrap()),
            want == "true"
        );
    }
    for (a, want) in fresh("decimal_digits_needed") {
        assert_eq!(
            decimal_digits_needed(a[0].parse().unwrap()),
            Ok(want.parse().unwrap())
        );
    }
}

#[test]
fn fresh_fractions_rounded() {
    let mut out = [0u8; 1000];
    for (a, want) in fresh("nearest_fraction_of") {
        let x: f64 = a[0].parse().unwrap();
        let (w, n, d) = nearest_fraction_of(x, a[1].parse().unwrap()).unwrap();
        assert_eq!(format!("{w},{n},{d}"), want, "{a:?}");
    }
    for (a, want) in fresh("nearest_fraction_error") {
        let x: f64 = a[0].parse().unwrap();
        let want: f64 = want.parse().unwrap();
        let got = nearest_fraction_error(x, a[1].parse().unwrap()).unwrap();
        let ulp = reference_ulp(want);
        assert!(
            got.is_finite() && want.is_finite() && (got - want).abs() <= ulp,
            "{a:?}: {got} {want}"
        );
    }
    for (a, want) in fresh("write_feet_inches") {
        let x: f64 = a[0].parse().unwrap();
        assert_eq!(
            write_feet_inches(x, a[1].parse().unwrap(), &mut out),
            Ok(want)
        );
    }
    for (a, want) in fresh("fraction_to_decimal_text") {
        let (text, exact) = want.split_once('|').unwrap();
        let got = fraction_to_decimal_text(
            a[0].parse().unwrap(),
            a[1].parse().unwrap(),
            a[2].parse().unwrap(),
            rounding(a[3]),
            &mut out,
        );
        assert_eq!(got, Ok((text, exact == "exact")), "{a:?}");
    }
}

#[test]
fn roman_edges_and_errors() {
    for bad in [0u16, 4000, u16::MAX] {
        let got = write_roman(bad, &mut String::new());
        assert!(
            matches!(got, Err(Error::InvalidInput { name: "value", .. })),
            "{bad}"
        );
    }
    for (n, s) in [
        (1, "I"),
        (3999, "MMMCMXCIX"),
        (3888, "MMMDCCCLXXXVIII"),
        (444, "CDXLIV"),
    ] {
        let mut out = String::new();
        write_roman(n, &mut out).unwrap();
        assert_eq!(out, s);
    }
    for bad in ["IIII", "IC", "VX", "IL", "", "iv", " IV", "IV ", "MMMM"] {
        assert!(
            matches!(parse_roman(bad), Err(Error::InvalidInput { .. })),
            "{bad:?}"
        );
    }
    for n in [3u16, 4, 8, 9, 39, 40, 399, 400] {
        let mut out = String::new();
        write_roman(n, &mut out).unwrap();
        assert_eq!(parse_roman(&out), Ok(n));
    }
}

struct Failing;
impl core::fmt::Write for Failing {
    fn write_str(&mut self, _: &str) -> core::fmt::Result {
        Err(core::fmt::Error)
    }
}

#[test]
fn every_error_variant_is_reachable() {
    assert!(matches!(
        write_radix(1, 1, &mut [0; 8]),
        Err(Error::InvalidInput { .. })
    ));
    assert!(matches!(
        write_radix(100, 10, &mut [0; 1]),
        Err(Error::Length { .. })
    ));
    assert!(matches!(
        parse_radix(&"9".repeat(100), 10),
        Err(Error::Overflow { .. })
    ));
    assert_eq!(write_roman(5, &mut Failing), Err(Error::Write));
    let e = write_radix(1, 37, &mut [0; 8]).unwrap_err();
    assert!(e.to_string().contains("base"));
    let e = parse_radix(&"9".repeat(100), 10).unwrap_err();
    assert!(e.to_string().contains("parse_radix"));
}

#[test]
fn cardinal_edges() {
    let mut out = [0u8; 1000];
    for v in [i128::MIN, i128::MAX, 0, -1] {
        let text = write_cardinal(v, &mut out).unwrap().to_owned();
        assert_eq!(parse_cardinal(&text), Ok(v), "{text}");
    }
    for v in [0u128, u128::MAX, u128::from(u64::MAX)] {
        assert!(write_ordinal(v, &mut out).is_ok());
        assert!(write_ordinal_number(v, &mut out).is_ok());
    }
    assert_eq!(
        write_ordinal_number(u128::MAX, &mut out),
        Ok("340282366920938463463374607431768211455th")
    );
    for v in [101u128, 111, 112, 113, 121, 1011] {
        let want = match v % 100 {
            11..=13 => "th",
            _ => match v % 10 {
                1 => "st",
                2 => "nd",
                3 => "rd",
                _ => "th",
            },
        };
        assert_eq!(
            write_ordinal_number(v, &mut out),
            Ok(format!("{v}{want}").as_str())
        );
    }
    for (v, s) in [
        (99, "ninety-nine"),
        (100, "one hundred"),
        (999, "nine hundred ninety-nine"),
        (1000, "one thousand"),
        (1_000_000, "one million"),
        (13, "thirteen"),
        (19, "nineteen"),
    ] {
        assert_eq!(write_cardinal(v, &mut out), Ok(s));
    }
}

#[test]
fn cardinal_parse_rules() {
    for bad in [
        "one hundred and one",
        "and",
        "minus zero",
        "",
        "One",
        "one  two",
        "one ",
        " one",
    ] {
        assert!(
            matches!(parse_cardinal(bad), Err(Error::InvalidInput { .. })),
            "{bad:?}"
        );
    }
    let mut out = [0u8; 1000];
    let max = write_cardinal(i128::MAX, &mut out).unwrap().to_owned();
    assert!(max.ends_with("twenty-seven"));
    let over = max.replace("twenty-seven", "twenty-eight");
    assert!(matches!(parse_cardinal(&over), Err(Error::Overflow { .. })));
    let under = format!("minus {}", max.replace("twenty-seven", "twenty-nine"));
    assert!(matches!(
        parse_cardinal(&under),
        Err(Error::Overflow { .. })
    ));
    let min = write_cardinal(i128::MIN, &mut out).unwrap().to_owned();
    assert_eq!(parse_cardinal(&min), Ok(i128::MIN));
}

#[test]
fn radix_edges() {
    let mut out = [0u8; 1000];
    for bad in [0u32, 1, 37, u32::MAX] {
        let a = write_radix(5, bad, &mut out);
        assert!(
            matches!(a, Err(Error::InvalidInput { name: "base", .. })),
            "{bad}"
        );
        let b = write_negative_radix(5, bad, &mut out);
        assert!(
            matches!(b, Err(Error::InvalidInput { name: "base", .. })),
            "{bad}"
        );
    }
    assert!(write_radix(5, 2, &mut out).is_ok() && write_radix(5, 36, &mut out).is_ok());
    assert!(write_negative_radix(5, 2, &mut out).is_ok());
    assert!(write_negative_radix(5, 36, &mut out).is_ok());
    for b in 2..=36 {
        for v in [i128::MIN, i128::MAX] {
            let t = write_radix(v, b, &mut out).unwrap().to_owned();
            assert_eq!(parse_radix(&t, b), Ok(v));
            let t = write_negative_radix(v, b, &mut out).unwrap().to_owned();
            assert_eq!(parse_negative_radix(&t, b), Ok(v));
        }
    }
    let t = write_balanced_ternary(i128::MIN, &mut out)
        .unwrap()
        .to_owned();
    assert_eq!(parse_balanced_ternary(&t), Ok(i128::MIN));
    assert_eq!(write_balanced_ternary(2, &mut out), Ok("+-"));
    assert_eq!(write_balanced_ternary(0, &mut out), Ok("0"));
}

#[test]
fn radix_parse_rules() {
    for bad in ["+1", " 1", "1_0", "", "-", "a", "1 "] {
        assert!(parse_radix(bad, 10).is_err(), "{bad:?}");
    }
    assert!(parse_radix("2", 2).is_err());
    for bad in ["-1", "+1", ""] {
        assert!(parse_negative_radix(bad, 10).is_err(), "{bad:?}");
    }
    for bad in ["", "2", "1", " +", "+ ", "a"] {
        assert!(parse_balanced_ternary(bad).is_err(), "{bad:?}");
    }
    let past = "170141183460469231731687303715884105728";
    assert!(matches!(parse_radix(past, 10), Err(Error::Overflow { .. })));
    let long = "1".repeat(100);
    assert!(matches!(
        parse_radix(&long, 10),
        Err(Error::Overflow { .. })
    ));
    assert!(matches!(
        parse_negative_radix(&long, 10),
        Err(Error::Overflow { .. })
    ));
    assert!(matches!(
        parse_balanced_ternary(&"+".repeat(100)),
        Err(Error::Overflow { .. })
    ));
}

#[test]
fn short_buffers_give_length_and_keep_out() {
    type Call = Box<dyn Fn(&mut [u8]) -> Result<usize, Error>>;
    let calls: Vec<(&str, Call)> = vec![
        (
            "cardinal",
            Box::new(|o| write_cardinal(-123_456, o).map(str::len)),
        ),
        (
            "ordinal",
            Box::new(|o| write_ordinal(123_456, o).map(str::len)),
        ),
        (
            "ordinal_number",
            Box::new(|o| write_ordinal_number(123_456, o).map(str::len)),
        ),
        (
            "radix",
            Box::new(|o| write_radix(-123_456, 7, o).map(str::len)),
        ),
        (
            "negative_radix",
            Box::new(|o| write_negative_radix(-123_456, 7, o).map(str::len)),
        ),
        (
            "balanced_ternary",
            Box::new(|o| write_balanced_ternary(-123_456, o).map(str::len)),
        ),
        (
            "mixed",
            Box::new(|o| write_mixed(-1001, 7, o).map(str::len)),
        ),
        (
            "fraction",
            Box::new(|o| write_fraction(-1001, 7, o).map(str::len)),
        ),
        (
            "decimal",
            Box::new(|o| {
                fraction_to_decimal_text(-22, 7, 5, Rounding::HalfUp, o).map(|r| r.0.len())
            }),
        ),
        (
            "feet",
            Box::new(|o| write_feet_inches(63.44, 16, o).map(str::len)),
        ),
    ];
    for (name, call) in calls {
        let n = call(&mut [0u8; 1000]).unwrap();
        assert!(
            matches!(call(&mut []), Err(Error::Length { .. })),
            "{name} empty"
        );
        let mut exact = vec![0u8; n];
        assert_eq!(call(&mut exact), Ok(n), "{name} exact");
        let mut short = vec![0xAAu8; n - 1];
        assert!(
            matches!(call(&mut short), Err(Error::Length { .. })),
            "{name} short"
        );
        assert!(short.iter().all(|&b| b == 0xAA), "{name} changed out");
    }
}

#[test]
fn fraction_errors() {
    let mut out = [0u8; 1000];
    assert!(write_mixed(1, 0, &mut out).is_err());
    assert!(write_fraction(1, 0, &mut out).is_err());
    assert!(best_fraction_exact(1, 0, 10).is_err());
    assert!(fraction_to_decimal_text(1, 0, 2, Rounding::HalfUp, &mut out).is_err());
    assert!(decimal_digits_needed(0).is_err());
    assert!(parse_fraction("1/0").is_err());
    for x in [f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
        assert!(matches!(
            float_to_fraction_exact(x),
            Err(Error::InvalidInput { .. })
        ));
        assert!(best_fraction(x, 10).is_err());
        assert!(nearest_fraction_of(x, 16).is_err());
        assert!(nearest_fraction_error(x, 16).is_err());
        assert!(write_feet_inches(x, 16, &mut out).is_err());
    }
}

#[test]
fn fraction_special_values() {
    assert_eq!(float_to_fraction_exact(0.0), Ok((0, 1)));
    assert_eq!(float_to_fraction_exact(-0.0), Ok((0, 1)));
    for x in [5e-324, f64::MIN_POSITIVE, f64::MAX, -f64::MAX] {
        let r = float_to_fraction_exact(x);
        assert!(r.is_ok() || matches!(r, Err(Error::Overflow { .. })), "{x}");
        let _ = best_fraction(x, 100);
    }
    assert!(matches!(
        best_fraction(1.5, 0),
        Err(Error::InvalidInput { .. })
    ));
    assert_eq!(best_fraction(2.4, 1), Ok((2, 1)));
    assert_eq!(best_fraction(2.6, 1), Ok((3, 1)));
    let _ = best_fraction(0.1, u64::MAX);
    let mut out = [0u8; 1000];
    assert!(fraction_to_decimal_text(1, 3, 100, Rounding::HalfUp, &mut out).is_ok());
    assert!(fraction_to_decimal_text(1, 3, 101, Rounding::HalfUp, &mut out).is_err());
    assert_eq!(
        fraction_to_decimal_text(7, 2, 0, Rounding::HalfUp, &mut out),
        Ok(("4", false))
    );
    let _ = fraction_to_decimal_text(i128::MIN, 3, 5, Rounding::HalfEven, &mut out);
    assert_eq!(write_mixed(-7, 2, &mut out), Ok("-3 1/2"));
    assert_eq!(write_fraction(-7, 2, &mut out), Ok("-7/2"));
    assert_eq!(
        fraction_to_decimal_text(-7, 3, 0, Rounding::TowardZero, &mut out),
        Ok(("-2", false))
    );
}

#[test]
fn round_trips_and_properties() {
    let mut out = [0u8; 1000];
    let mut seen = std::collections::HashSet::new();
    for v in -5000i128..=5000 {
        let c = write_cardinal(v, &mut out).unwrap().to_owned();
        assert_eq!(parse_cardinal(&c), Ok(v));
        assert!(seen.insert(c.clone()), "{c}");
        if v > 0 {
            assert_eq!(c.len() + 6, write_cardinal(-v, &mut out).unwrap().len());
            assert_eq!(write_cardinal(-v, &mut out).unwrap(), format!("minus {c}"));
            let o = write_ordinal(v.unsigned_abs(), &mut out)
                .unwrap()
                .to_owned();
            let stem = |s: &str| s.rfind([' ', '-']).map_or(0, |i| i + 1);
            assert_eq!(o[..stem(&o)], c[..stem(&c)], "{v}");
        }
        let t = write_balanced_ternary(v, &mut out).unwrap().to_owned();
        let flipped: String = t
            .chars()
            .map(|ch| match ch {
                '+' => '-',
                '-' => '+',
                c => c,
            })
            .collect();
        assert_eq!(write_balanced_ternary(-v, &mut out), Ok(flipped.as_str()));
        assert_eq!(write_radix(v, 10, &mut out), Ok(v.to_string().as_str()));
        let hex = format!("{}{:x}", if v < 0 { "-" } else { "" }, v.abs());
        assert_eq!(write_radix(v, 16, &mut out), Ok(hex.as_str()));
        assert_eq!(
            parse_negative_radix(write_negative_radix(v, 10, &mut out).unwrap(), 10),
            Ok(v)
        );
    }
    for n in 1u16..=3999 {
        let mut s = String::new();
        write_roman(n, &mut s).unwrap();
        assert_eq!(parse_roman(&s), Ok(n));
    }
}

#[test]
fn decimal_helpers_agree() {
    let mut out = [0u8; 1000];
    for d in 1u128..=2000 {
        let finite = is_terminating_decimal(d);
        let need = decimal_digits_needed(d);
        assert_eq!(finite, need.is_ok(), "{d}");
        if let Ok(k) = need {
            let (_, exact) =
                fraction_to_decimal_text(1, d, k, Rounding::HalfEven, &mut out).unwrap();
            assert!(exact, "{d}");
        }
    }
    let _ = big(|o| write_fraction(3, 4, o));
}

#[test]
fn go_cgo_has_every_fraction_function() {
    let cgo = include_str!("../go/cgo/numconvcgo.go");
    let pure = include_str!("../go/fraction.go");
    let mut missing = Vec::new();
    for line in pure.lines().filter_map(|l| l.strip_prefix("func ")) {
        let name = line.split('(').next().unwrap();
        if name.starts_with(|c: char| c.is_ascii_uppercase())
            && !cgo.contains(&format!("func {name}("))
        {
            missing.push(name);
        }
    }
    assert!(missing.is_empty(), "go/cgo lacks: {missing:?}");
}

#[cfg(test)]
fn gcd(a: u128, b: u128) -> u128 {
    if b == 0 { a } else { gcd(b, a % b) }
}

#[test]
fn digits_length_order_and_uniqueness() {
    let mut out = [0u8; 400];
    for base in [2u32, 3, 10, 16, 36] {
        let mut seen = std::collections::HashSet::new();
        let mut last = String::from("0");
        for v in 1i128..3000 {
            let mut digits = 0;
            let mut left = v;
            while left > 0 {
                left /= i128::from(base);
                digits += 1;
            }
            let text = write_radix(v, base, &mut out).unwrap().to_owned();
            assert_eq!(text.len(), digits, "{v} base {base}");
            assert!(!text.starts_with('0'));
            assert!((last.len(), &last) < (text.len(), &text), "{v} base {base}");
            assert!(seen.insert(text.clone()));
            assert_eq!(write_radix(v, base, &mut out), Ok(text.as_str()));
            last = text;
        }
        let mut seen = std::collections::HashSet::new();
        for v in -5000i128..=5000 {
            assert!(seen.insert(write_negative_radix(v, base, &mut out).unwrap().to_owned()));
        }
    }
    let mut seen = std::collections::HashSet::new();
    for v in -5000i128..=5000 {
        assert!(seen.insert(write_balanced_ternary(v, &mut out).unwrap().to_owned()));
    }
    let mut seen = std::collections::HashSet::new();
    for n in 1u16..=3999 {
        let mut s = String::new();
        write_roman(n, &mut s).unwrap();
        assert!(seen.insert(s));
    }
}

#[test]
fn fraction_properties() {
    let mut out = [0u8; 400];
    for i in 0..1000u128 {
        let (n, d) = (i128::try_from(i).unwrap() * 7919 - 3_000_000, (i % 997) + 1);
        let g = gcd(n.unsigned_abs(), d);
        let want = (n / i128::try_from(g).unwrap(), d / g);
        let text = write_fraction(n, d, &mut out).unwrap().to_owned();
        assert_eq!(parse_fraction(&text), Ok(want), "{n}/{d}");
    }
    for x in [
        core::f64::consts::PI,
        core::f64::consts::E,
        0.1,
        1234.5678,
        0.3333,
    ] {
        let (xn, xd) = float_to_fraction_exact(x).unwrap();
        let xn = xn.unsigned_abs();
        let mut last: Option<(u128, u128)> = None;
        for limit in 1u64..=300 {
            let (p, q) = best_fraction(x, limit).unwrap();
            assert!(q <= u128::from(limit));
            assert_eq!(best_fraction(x, limit), best_fraction(x, limit));
            let num = (xn * q).abs_diff(p.unsigned_abs() * xd);
            let err = (num, xd * q);
            if let Some(prev) = last {
                assert!(err.0 * prev.1 <= prev.0 * err.1, "{x} {limit}");
            }
            last = Some(err);
        }
        let big = u64::try_from(xd).unwrap();
        assert_eq!(best_fraction(x, big), float_to_fraction_exact(x), "{x}");
    }
    let _ = is_terminating_decimal(0);
    for text in ["zero one", "one thousand zero"] {
        assert!(parse_cardinal(text).is_err(), "{text}");
    }
}

#[test]
fn fresh_best_fraction_entry_points_agree() {
    for (a, want) in fresh("best_fraction_exact") {
        let n = a[0].parse().unwrap();
        let d = a[1].parse().unwrap();
        let limit = a[2].parse().unwrap();
        let got = best_fraction_exact(n, d, limit).unwrap();
        let x = a[0].parse::<f64>().unwrap() / a[1].parse::<f64>().unwrap();
        assert_eq!(float_to_fraction_exact(x), Ok((n, d)), "{a:?}");
        assert_eq!(best_fraction(x, limit), Ok(got), "{a:?}");
        assert!(want.split('|').any(|w| w == fraction_text(got)), "{a:?}");
    }
    for (a, want) in fresh("best_fraction_text") {
        let x: f64 = a[0].parse().unwrap();
        let limit = a[1].parse().unwrap();
        let (n, d) = decimal_text_to_fraction(a[0]).unwrap();
        assert_eq!(float_to_fraction_exact(x), Ok((n, d)), "{a:?}");
        let got = best_fraction(x, limit).unwrap();
        assert!(want.split('|').any(|w| w == fraction_text(got)), "{a:?}");
        assert_eq!(best_fraction_exact(n, d, limit), Ok(got), "{a:?}");
        assert_eq!(best_fraction_text(a[0], limit), Ok(got), "{a:?}");
    }
}

#[cfg(test)]
fn rounded_units(n: i128, d: u128, digits: u32, mode: Rounding) -> (i128, bool) {
    let mut out = [0; 160];
    let (text, exact) = fraction_to_decimal_text(n, d, digits, mode, &mut out).unwrap();
    let units = text.replace('.', "").parse().unwrap();
    assert!(
        !text.starts_with('-') || units != 0,
        "negative zero: {text}"
    );
    (units, exact)
}

#[test]
fn rounding_modes_obey_ties_and_signs() {
    let mut ties = [0; 2];
    for n in -64_i128..=64 {
        for d in 1_u128..=40 {
            for digits in 0..=3 {
                let scaled = n * 10_i128.pow(digits);
                let magnitude = scaled.unsigned_abs();
                let whole = magnitude / d;
                let remainder = magnitude % d;
                let tie = remainder * 2 == d;
                let sign = n.signum();
                let up = whole + u128::from(remainder * 2 >= d);
                let even = whole + u128::from(remainder * 2 > d || (tie && whole % 2 == 1));
                let toward = rounded_units(n, d, digits, Rounding::TowardZero);
                let half_up = rounded_units(n, d, digits, Rounding::HalfUp);
                let half_even = rounded_units(n, d, digits, Rounding::HalfEven);
                assert_eq!(
                    toward,
                    (sign * i128::try_from(whole).unwrap(), remainder == 0)
                );
                assert_eq!(
                    half_up,
                    (sign * i128::try_from(up).unwrap(), remainder == 0)
                );
                assert_eq!(
                    half_even,
                    (sign * i128::try_from(even).unwrap(), remainder == 0)
                );
                assert!(toward.0.unsigned_abs() <= half_up.0.unsigned_abs());
                if tie {
                    assert_eq!(half_even.0 % 2, 0);
                    ties[usize::from(n < 0)] += 1;
                } else {
                    assert_eq!(half_even, half_up, "{n}/{d}, digits={digits}");
                }
            }
        }
    }
    assert!(ties.iter().all(|&count| count > 0));
}
