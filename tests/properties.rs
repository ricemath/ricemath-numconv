//! Property tests with a fixed seed: laws, symmetry and round trips. A failure gives the seed case.

use core::fmt::Write;
use ricemath_numconv::roman::{parse_roman, write_roman};
use ricemath_numconv::*;

const CASES: u32 = 2000;

/// The xorshift64 generator. Each test has its own fixed seed.
struct Random(u64);

impl Random {
    fn next(&mut self) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        self.0
    }

    /// A signed number with a random size of 1 to 127 bits.
    fn signed(&mut self) -> i128 {
        let bits = 1 + self.next() % 126;
        let wide = (u128::from(self.next()) << 64) | u128::from(self.next());
        let value = i128::try_from(wide >> (128 - bits)).unwrap();
        if self.next() & 1 == 0 { value } else { -value }
    }

    /// A number in `low..high`.
    fn number(&mut self, low: f64, high: f64) -> f64 {
        let top = u32::try_from(self.next() >> 32).unwrap();
        low + (high - low) * f64::from(top) / 4_294_967_296.0
    }
}

fn text(call: impl FnOnce(&mut [u8]) -> Result<&str, Error>) -> String {
    call(&mut [0_u8; 600]).unwrap().to_string()
}

#[test]
fn roman_round_trip() {
    let mut random = Random(11);
    for _ in 0..CASES {
        let value = u16::try_from(1 + random.next() % 3999).unwrap();
        let mut out = String::new();
        write_roman(value, &mut out).unwrap();
        assert_eq!(parse_roman(&out), Ok(value), "{out}");
    }
}

#[test]
fn cardinal_round_trip_and_sign_symmetry() {
    let mut random = Random(12);
    for _ in 0..CASES {
        let value = random.signed();
        let words = text(|o| write_cardinal(value, o));
        assert_eq!(parse_cardinal(&words), Ok(value), "{words}");
        let opposite = text(|o| write_cardinal(-value, o));
        let (positive, negative) = if value > 0 {
            (&words, &opposite)
        } else {
            (&opposite, &words)
        };
        if value != 0 {
            assert_eq!(*negative, format!("minus {positive}"), "{value}");
        }
    }
}

#[test]
fn ordinal_number_ends_with_the_ordinal_suffix() {
    let mut random = Random(13);
    for _ in 0..CASES {
        let value = random.signed().unsigned_abs();
        let number = text(|o| write_ordinal_number(value, o));
        let digits = value.to_string();
        let suffix = number.strip_prefix(&digits).unwrap();
        let tens = value % 100;
        let want = match (value % 10, tens / 10 == 1) {
            (1, false) => "st",
            (2, false) => "nd",
            (3, false) => "rd",
            _ => "th",
        };
        assert_eq!(suffix, want, "{value}");
    }
}

#[test]
fn radix_round_trips() {
    let mut random = Random(14);
    for _ in 0..CASES {
        let value = random.signed();
        let base = u32::try_from(2 + random.next() % 35).unwrap();
        let digits = text(|o| write_radix(value, base, o));
        assert_eq!(parse_radix(&digits, base), Ok(value), "{value} base {base}");
        let negative = text(|o| write_negative_radix(value, base, o));
        assert_eq!(
            parse_negative_radix(&negative, base),
            Ok(value),
            "{value} base -{base}"
        );
        let ternary = text(|o| write_balanced_ternary(value, o));
        assert_eq!(
            parse_balanced_ternary(&ternary),
            Ok(value),
            "{value} ternary"
        );
    }
}

#[test]
fn balanced_ternary_negation_swaps_the_signs() {
    let mut random = Random(15);
    for _ in 0..CASES {
        let value = random.signed();
        let a = text(|o| write_balanced_ternary(value, o));
        let b = text(|o| write_balanced_ternary(-value, o));
        let swapped: String = a
            .chars()
            .map(|c| match c {
                '+' => '-',
                '-' => '+',
                other => other,
            })
            .collect();
        assert_eq!(b, swapped, "{value}");
    }
}

#[test]
fn exact_float_fraction_is_the_float() {
    let mut random = Random(16);
    for _ in 0..CASES {
        let k = i32::try_from(random.next() >> 40).unwrap() - (1 << 23);
        let m = random.next() % 20;
        // k / 2^m is exact in binary floating point, so the fraction is k / 2^m in lowest terms.
        let x = f64::from(k) / f64::from(1_u32 << m);
        let (n, d) = float_to_fraction_exact(x).unwrap();
        assert_eq!(
            n * (1_i128 << m),
            i128::from(k) * i128::try_from(d).unwrap(),
            "{x}"
        );
    }
}

#[test]
fn best_fraction_recovers_a_small_ratio_and_respects_the_limit() {
    let mut random = Random(17);
    for _ in 0..CASES {
        let a = i32::try_from(random.next() % 20_001).unwrap() - 10_000;
        let b = 1 + random.next() % 1000;
        let x = f64::from(a) / f64::from(u32::try_from(b).unwrap());
        let (n, d) = best_fraction(x, b).unwrap();
        // The ratio a/b has a denominator of at most b, and it is the closest fraction to x.
        assert_eq!(
            n * i128::from(b),
            i128::from(a) * i128::try_from(d).unwrap(),
            "{a}/{b}"
        );
        let limit = 1 + random.next() % b;
        let (_, d) = best_fraction(x, limit).unwrap();
        assert!(d >= 1 && d <= u128::from(limit), "{x} {limit}");
    }
}

#[test]
fn fraction_text_round_trip() {
    let mut random = Random(18);
    for _ in 0..CASES {
        let n = i128::from(i64::try_from(random.next() >> 2).unwrap())
            * if random.next() & 1 == 0 { 1 } else { -1 };
        let d = u128::from(random.next() >> 2) + 1;
        let (rn, rd) = best_fraction_exact(n, d, u64::MAX).unwrap();
        let shown = text(|o| write_fraction(rn, rd, o));
        assert_eq!(parse_fraction(&shown), Ok((rn, rd)), "{n}/{d}");
        let mut mixed = String::new();
        write!(mixed, "{}", text(|o| write_mixed(rn, rd, o))).unwrap();
        assert_eq!(parse_fraction(&mixed), Ok((rn, rd)), "{n}/{d}");
    }
}

#[test]
fn decimal_text_matches_the_exact_fraction() {
    let mut random = Random(19);
    for _ in 0..CASES {
        let whole = random.next() % 100_000;
        let tail = random.next() % 10_000;
        let text = format!("{whole}.{tail:04}");
        let (n, d) = decimal_text_to_fraction(&text).unwrap();
        assert_eq!(
            n * 10_000,
            i128::from(whole * 10_000 + tail) * i128::try_from(d).unwrap(),
            "{text}"
        );
        assert!(is_terminating_decimal(d), "{text}");
    }
}

#[test]
fn nearest_fraction_error_is_half_a_step_at_most() {
    let mut random = Random(20);
    for _ in 0..CASES {
        let x = random.number(0.0, 1000.0);
        let step = u32::try_from(1 + random.next() % 64).unwrap();
        let error = nearest_fraction_error(x, u64::from(step)).unwrap();
        assert!(
            error.abs() <= 0.5 / f64::from(step) * (1.0 + 1e-9),
            "{x} {step}"
        );
    }
}
