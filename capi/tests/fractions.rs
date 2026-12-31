//! The C exports of the fraction functions against `tests/fixtures/fraction.tsv`.
use core::ptr::null_mut;
use ricemath_numconv_capi::*;

/// Independent fresh rows, with a minimum for every public entry point.
#[cfg(test)]
fn fresh_rows(function: &str) -> Vec<(Vec<&'static str>, &'static str)> {
    let found: Vec<_> = include_str!("../../tests/sverif/generated/fresh_points.tsv")
        .lines()
        .skip(2)
        .filter_map(|line| {
            let c: Vec<_> = line.split('\t').collect();
            (c[0] == function).then(|| (c[1].split(';').collect(), c[2]))
        })
        .collect();
    assert!(
        found.len() >= 50,
        "{function}: need at least 50 independent rows"
    );
    found
}

#[test]
fn fresh_roman_text() {
    for (args, value) in fresh_rows("roman_text") {
        let n: u16 = value.parse().unwrap();
        let got = words(|o, s, needed| {
            // SAFETY: output pointers are live and distinct; null output requests its size.
            unsafe { rm_numconv_write_roman(n, o, s, needed, null_mut()) }
        });
        assert_eq!(got.as_deref(), Ok(args[0]));
        let mut parsed = 0;
        // SAFETY: the input slice and output pointer are live and distinct.
        let status = unsafe {
            rm_numconv_parse_roman(args[0].as_ptr(), args[0].len(), &raw mut parsed, null_mut())
        };
        assert_eq!(status, 0);
        assert_eq!(parsed, n);
    }
}

#[test]
fn fresh_cardinal() {
    for (args, value) in fresh_rows("cardinal") {
        let n = RmI128::from(args[0].parse::<i128>().unwrap());

        let got = words(|o, s, needed| {
            // SAFETY: output pointers are live and distinct; null output requests its size.
            unsafe { rm_numconv_write_cardinal(n, o, s, needed, null_mut()) }
        });
        assert_eq!(got.as_deref(), Ok(value));
        let mut parsed = RmI128::from(0);
        // SAFETY: the input slice and output pointer are live and distinct.
        let status = unsafe {
            rm_numconv_parse_cardinal(value.as_ptr(), value.len(), &raw mut parsed, null_mut())
        };
        assert_eq!(status, 0);
        assert_eq!(shown(parsed, RmU128::from(1)), format!("{}/1", args[0]));
    }
}

#[test]
fn fresh_ordinal() {
    for (args, value) in fresh_rows("ordinal") {
        let n = RmU128::from(args[0].parse::<u128>().unwrap());

        let got = words(|o, s, needed| {
            // SAFETY: output pointers are live and distinct; null output requests its size.
            unsafe { rm_numconv_write_ordinal(n, o, s, needed, null_mut()) }
        });
        assert_eq!(got.as_deref(), Ok(value));
    }
}

#[test]
fn fresh_ordinal_number() {
    for (args, value) in fresh_rows("ordinal_number") {
        let n = RmU128::from(args[0].parse::<u128>().unwrap());

        let got = words(|o, s, needed| {
            // SAFETY: output pointers are live and distinct; null output requests its size.
            unsafe { rm_numconv_write_ordinal_number(n, o, s, needed, null_mut()) }
        });
        assert_eq!(got.as_deref(), Ok(value));
    }
}

#[test]
fn fresh_radix() {
    for (args, value) in fresh_rows("radix") {
        let n = RmI128::from(args[0].parse::<i128>().unwrap());
        let base = args[1].parse().unwrap();
        let got = words(|o, s, needed| {
            // SAFETY: output pointers are live and distinct; null output requests its size.
            unsafe { rm_numconv_write_radix(n, base, o, s, needed, null_mut()) }
        });
        assert_eq!(got.as_deref(), Ok(value));
        let mut parsed = RmI128::from(0);
        // SAFETY: the input slice and output pointer are live and distinct.
        let status = unsafe {
            rm_numconv_parse_radix(
                value.as_ptr(),
                value.len(),
                base,
                &raw mut parsed,
                null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(shown(parsed, RmU128::from(1)), format!("{}/1", args[0]));
    }
}

#[test]
fn fresh_negative_radix() {
    for (args, value) in fresh_rows("negative_radix") {
        let n = RmI128::from(args[0].parse::<i128>().unwrap());
        let base = args[1].parse().unwrap();
        let got = words(|o, s, needed| {
            // SAFETY: output pointers are live and distinct; null output requests its size.
            unsafe { rm_numconv_write_negative_radix(n, base, o, s, needed, null_mut()) }
        });
        assert_eq!(got.as_deref(), Ok(value));
        let mut parsed = RmI128::from(0);
        // SAFETY: the input slice and output pointer are live and distinct.
        let status = unsafe {
            rm_numconv_parse_negative_radix(
                value.as_ptr(),
                value.len(),
                base,
                &raw mut parsed,
                null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(shown(parsed, RmU128::from(1)), format!("{}/1", args[0]));
    }
}

#[test]
fn fresh_balanced_ternary() {
    for (args, value) in fresh_rows("balanced_ternary") {
        let n = RmI128::from(args[0].parse::<i128>().unwrap());

        let got = words(|o, s, needed| {
            // SAFETY: output pointers are live and distinct; null output requests its size.
            unsafe { rm_numconv_write_balanced_ternary(n, o, s, needed, null_mut()) }
        });
        assert_eq!(got.as_deref(), Ok(value));
        let mut parsed = RmI128::from(0);
        // SAFETY: the input slice and output pointer are live and distinct.
        let status = unsafe {
            rm_numconv_parse_balanced_ternary(
                value.as_ptr(),
                value.len(),
                &raw mut parsed,
                null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(shown(parsed, RmU128::from(1)), format!("{}/1", args[0]));
    }
}

#[test]
fn fresh_decimal_text_to_fraction() {
    for (args, value) in fresh_rows("decimal_text_to_fraction") {
        // SAFETY: input slices and the distinct output pointers remain live for the call.
        let got = pair(|n, d, e| unsafe {
            rm_numconv_decimal_text_to_fraction(args[0].as_ptr(), args[0].len(), n, d, e)
        });
        assert_eq!(got.as_deref(), Ok(value));
    }
}

#[test]
fn fresh_parse_fraction() {
    for (args, value) in fresh_rows("parse_fraction") {
        // SAFETY: input slices and the distinct output pointers remain live for the call.
        let got = pair(|n, d, e| unsafe {
            rm_numconv_parse_fraction(args[0].as_ptr(), args[0].len(), n, d, e)
        });
        assert_eq!(got.as_deref(), Ok(value));
    }
}

#[test]
fn fresh_best_fraction_text() {
    for (args, value) in fresh_rows("best_fraction_text") {
        // SAFETY: input slices and the distinct output pointers remain live for the call.
        let got = pair(|n, d, e| unsafe {
            rm_numconv_best_fraction_text(
                args[0].as_ptr(),
                args[0].len(),
                args[1].parse().unwrap(),
                n,
                d,
                e,
            )
        });
        let got = got.unwrap();
        assert!(value.split('|').any(|candidate| candidate == got));
    }
}

#[test]
fn fresh_float_to_fraction_exact() {
    for (args, value) in fresh_rows("float_to_fraction_exact") {
        // SAFETY: input slices and the distinct output pointers remain live for the call.
        let got = pair(|n, d, e| unsafe {
            rm_numconv_float_to_fraction_exact(args[0].parse().unwrap(), n, d, e)
        });
        assert_eq!(got.as_deref(), Ok(value));
    }
}

#[test]
fn fresh_best_fraction() {
    for (args, value) in fresh_rows("best_fraction") {
        // SAFETY: input slices and the distinct output pointers remain live for the call.
        let got = pair(|n, d, e| unsafe {
            rm_numconv_best_fraction(args[0].parse().unwrap(), args[1].parse().unwrap(), n, d, e)
        });
        assert_eq!(got.as_deref(), Ok(value));
    }
}

#[test]
fn fresh_best_fraction_exact() {
    for (args, value) in fresh_rows("best_fraction_exact") {
        let n = RmI128::from(args[0].parse::<i128>().unwrap());
        let d = RmU128::from(args[1].parse::<u128>().unwrap());
        // SAFETY: input slices and the distinct output pointers remain live for the call.
        let got = pair(|out_n, out_d, e| unsafe {
            rm_numconv_best_fraction_exact(n, d, args[2].parse().unwrap(), out_n, out_d, e)
        });
        let got = got.unwrap();
        assert!(value.split('|').any(|candidate| candidate == got));
    }
}

#[test]
fn fresh_write_mixed() {
    for (args, value) in fresh_rows("write_mixed") {
        let got = words(|o, s, needed| {
            // SAFETY: all pointers are live and distinct; null output requests its size.
            unsafe {
                rm_numconv_write_mixed(
                    RmI128::from(args[0].parse::<i128>().unwrap()),
                    RmU128::from(args[1].parse::<u128>().unwrap()),
                    o,
                    s,
                    needed,
                    null_mut(),
                )
            }
        });
        assert_eq!(got.as_deref(), Ok(value));
    }
}

#[test]
fn fresh_write_fraction() {
    for (args, value) in fresh_rows("write_fraction") {
        let got = words(|o, s, needed| {
            // SAFETY: all pointers are live and distinct; null output requests its size.
            unsafe {
                rm_numconv_write_fraction(
                    RmI128::from(args[0].parse::<i128>().unwrap()),
                    RmU128::from(args[1].parse::<u128>().unwrap()),
                    o,
                    s,
                    needed,
                    null_mut(),
                )
            }
        });
        assert_eq!(got.as_deref(), Ok(value));
    }
}

#[test]
fn fresh_write_feet_inches() {
    for (args, value) in fresh_rows("write_feet_inches") {
        let got = words(|o, s, needed| {
            // SAFETY: all pointers are live and distinct; null output requests its size.
            unsafe {
                rm_numconv_write_feet_inches(
                    args[0].parse().unwrap(),
                    args[1].parse().unwrap(),
                    o,
                    s,
                    needed,
                    null_mut(),
                )
            }
        });
        assert_eq!(got.as_deref(), Ok(value));
    }
}

#[test]
fn fresh_fraction_to_decimal_text() {
    for (args, value) in fresh_rows("fraction_to_decimal_text") {
        let mode = match args[3] {
            "half-even" => 0,
            "half-up" => 1,
            "toward-zero" => 2,
            other => panic!("unknown rounding: {other}"),
        };
        let mut exact = 0;
        let got = words(|o, s, needed| {
            // SAFETY: all pointers are live and distinct; null output requests its size.
            unsafe {
                rm_numconv_fraction_to_decimal_text(
                    RmI128::from(args[0].parse::<i128>().unwrap()),
                    RmU128::from(args[1].parse::<u128>().unwrap()),
                    args[2].parse().unwrap(),
                    mode,
                    o,
                    s,
                    needed,
                    &raw mut exact,
                    null_mut(),
                )
            }
        });
        let flag = if exact != 0 { "exact" } else { "inexact" };
        assert_eq!(format!("{}|{flag}", got.unwrap()), value);
    }
}

#[test]
fn fresh_nearest_fraction_of() {
    for (args, value) in fresh_rows("nearest_fraction_of") {
        let (mut whole, mut n, mut d) = (RmI128::from(0), RmI128::from(0), RmU128::from(0));
        // SAFETY: all output pointers are live and distinct.
        let status = unsafe {
            rm_numconv_nearest_fraction_of(
                args[0].parse().unwrap(),
                args[1].parse().unwrap(),
                &raw mut whole,
                &raw mut n,
                &raw mut d,
                null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(
            format!(
                "{},{}",
                shown(whole, RmU128::from(1)).strip_suffix("/1").unwrap(),
                shown(n, d).replace('/', ",")
            ),
            value
        );
    }
}

/// The allowed absolute error for a finite reference.
#[cfg(test)]
fn reference_ulp(reference: f64) -> f64 {
    let binade = f64::from_bits(reference.to_bits() & (0x7ff_u64 << 52));
    (binade * f64::EPSILON).max(f64::from_bits(1))
}

/// Finite results use one ulp in the reference binade, including at zero.
#[cfg(test)]
fn within_reference_ulp(got: f64, reference: f64) -> bool {
    got.is_finite() && reference.is_finite() && (got - reference).abs() <= reference_ulp(reference)
}

#[test]
fn reference_ulp_comparison_rejects_wider_errors() {
    // Given finite references, one ulp passes and two ulps fail for both signs.
    for magnitude in [
        0.0,
        f64::from_bits(1),
        f64::from_bits(f64::MIN_POSITIVE.to_bits() - 1),
        f64::MIN_POSITIVE,
        1.0,
        1.5,
        f64::MAX,
    ] {
        let direction = if magnitude.to_bits() == f64::MAX.to_bits() {
            -1.0
        } else {
            1.0
        };
        for sign in [-1.0, 1.0] {
            let reference = sign * magnitude;
            let step = sign * direction * reference_ulp(reference);
            assert!(within_reference_ulp(reference, reference));
            assert!(
                within_reference_ulp(reference + step, reference),
                "{reference}"
            );
            assert!(
                !within_reference_ulp(reference + 2.0 * step, reference),
                "{reference}"
            );
        }
    }
    for nonfinite in [f64::NAN, f64::INFINITY, f64::NEG_INFINITY] {
        assert!(!within_reference_ulp(nonfinite, 0.0));
        assert!(!within_reference_ulp(0.0, nonfinite));
        assert!(!within_reference_ulp(nonfinite, nonfinite));
    }
    // Below a power of two, two adjacent floats still fit its reference-binade ulp.
    let below_one = f64::from_bits(1.0_f64.to_bits() - 2);
    assert!(within_reference_ulp(below_one, 1.0));
    assert!(within_reference_ulp(-below_one, -1.0));
}

#[test]
fn reference_ulp_uses_binade_spacing() {
    for reference in [
        0.0,
        -0.0,
        f64::from_bits(1),
        -f64::from_bits(1),
        f64::from_bits(f64::MIN_POSITIVE.to_bits() - 1),
        f64::MIN_POSITIVE,
        1.0,
        1.5,
        -1.5,
        f64::MAX,
        -f64::MAX,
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

#[test]
fn fresh_nearest_fraction_error() {
    for (args, value) in fresh_rows("nearest_fraction_error") {
        let mut got = 0.0;
        let want: f64 = value.parse().unwrap();
        // SAFETY: the output pointer is live for the call.
        let status = unsafe {
            rm_numconv_nearest_fraction_error(
                args[0].parse().unwrap(),
                args[1].parse().unwrap(),
                &raw mut got,
                null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert!(within_reference_ulp(got, want), "{got} != {want}");
    }
}

#[test]
fn fresh_is_terminating_decimal() {
    for (args, value) in fresh_rows("is_terminating_decimal") {
        let mut got = 0;
        // SAFETY: the output pointer is live for the call.
        let status = unsafe {
            rm_numconv_is_terminating_decimal(
                RmU128::from(args[0].parse::<u128>().unwrap()),
                &raw mut got,
                null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!((got != 0).to_string(), value);
    }
}

#[test]
fn fresh_decimal_digits_needed() {
    for (args, value) in fresh_rows("decimal_digits_needed") {
        let mut got = 0;
        // SAFETY: the output pointer is live for the call.
        let status = unsafe {
            rm_numconv_decimal_digits_needed(
                RmU128::from(args[0].parse::<u128>().unwrap()),
                &raw mut got,
                null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(got.to_string(), value);
    }
}

const TABLE: &str = include_str!("../../tests/fixtures/fraction.tsv");

#[cfg(test)]
fn rows(function: &str) -> Vec<(Vec<&'static str>, &'static str, &'static str, &'static str)> {
    let found: Vec<_> = TABLE
        .lines()
        .skip(2)
        .filter_map(|line| {
            let c: Vec<&str> = line.split('\t').collect();
            (c[0] == function).then(|| (c[1].split(';').collect(), c[2], c[3], c[4]))
        })
        .collect();
    assert!(!found.is_empty(), "no rows for {function}");
    found
}

#[cfg(test)]
fn shown(num: RmI128, den: RmU128) -> String {
    let n = (i128::from(num.high) << 64) | i128::from(num.low);
    let d = (u128::from(den.high) << 64) | u128::from(den.low);
    format!("{n}/{d}")
}

#[cfg(test)]
fn big(text: &str) -> (RmI128, RmU128) {
    let (n, d) = text.split_once('/').unwrap_or((text, "1"));
    (
        RmI128::from(n.parse::<i128>().unwrap()),
        RmU128::from(d.parse::<u128>().unwrap()),
    )
}

/// Runs a call that gives a fraction and returns its text or the status.
#[cfg(test)]
fn pair(call: impl FnOnce(*mut RmI128, *mut RmU128, *mut RmDetail) -> i32) -> Result<String, i32> {
    let (mut num, mut den) = (RmI128::from(0), RmU128::from(0));
    let mut detail = RmDetail {
        kind: 0,
        argument: core::ptr::null(),
        argument_len: 0,
        reason: core::ptr::null(),
        reason_len: 0,
        expected: 0,
        found: 0,
    };
    match call(&raw mut num, &raw mut den, &raw mut detail) {
        0 => Ok(shown(num, den)),
        status => {
            assert_eq!(detail.kind, status);
            Err(status)
        }
    }
}

/// Runs a call that writes text and returns the text.
#[cfg(test)]
fn words(mut call: impl FnMut(*mut u8, usize, *mut usize) -> i32) -> Result<String, i32> {
    let mut needed = 0;
    let status = call(null_mut(), 0, &raw mut needed);
    if status != 0 {
        return Err(status);
    }
    let mut out = vec![0; needed];
    let status = call(out.as_mut_ptr(), out.len(), &raw mut needed);
    assert_eq!(status, 0);
    Ok(String::from_utf8(out).unwrap())
}

#[test]
fn text_functions_match_fixtures() {
    for (args, _, value, _) in rows("decimal_text_to_fraction") {
        let t = args[0].as_bytes();
        // SAFETY: all pointers are live and distinct.
        let got = pair(|n, d, e| unsafe {
            rm_numconv_decimal_text_to_fraction(t.as_ptr(), t.len(), n, d, e)
        });
        assert_eq!(got.as_deref(), Ok(value), "{}", args[0]);
    }
    for (args, error, value, _) in rows("parse_fraction") {
        let t = args[0].as_bytes();
        // SAFETY: all pointers are live and distinct. An empty slice has a dangling non-null pointer.
        let got =
            pair(|n, d, e| unsafe { rm_numconv_parse_fraction(t.as_ptr(), t.len(), n, d, e) });
        if error.is_empty() {
            assert_eq!(got.as_deref(), Ok(value), "{}", args[0]);
        } else {
            assert_eq!(got, Err(1), "{}", args[0]);
        }
    }
    for (args, _, value, _) in rows("best_fraction_text") {
        let t = args[0].as_bytes();
        let m: u64 = args[1].parse().unwrap();
        // SAFETY: all pointers are live and distinct.
        let got = pair(|n, d, e| unsafe {
            rm_numconv_best_fraction_text(t.as_ptr(), t.len(), m, n, d, e)
        });
        assert_eq!(got.as_deref(), Ok(value), "{}", args[0]);
    }
}

#[test]
fn double_functions_match_fixtures() {
    for (args, _, value, _) in rows("float_to_fraction_exact") {
        let x: f64 = args[0].parse().unwrap();
        // SAFETY: all pointers are live and distinct.
        let got = pair(|n, d, e| unsafe { rm_numconv_float_to_fraction_exact(x, n, d, e) });
        assert_eq!(got.as_deref(), Ok(value), "{}", args[0]);
    }
    for (args, _, value, _) in rows("best_fraction") {
        let x: f64 = args[0].parse().unwrap();
        let m: u64 = args[1].parse().unwrap();
        // SAFETY: all pointers are live and distinct.
        let got = pair(|n, d, e| unsafe { rm_numconv_best_fraction(x, m, n, d, e) });
        let got = got.unwrap();
        assert!(value.split('|').any(|v| v == got), "{}", args[0]);
    }
    for (args, _, value, _) in rows("nearest_fraction_of") {
        let x: f64 = args[0].parse().unwrap();
        let m: u64 = args[1].parse().unwrap();
        let (mut whole, mut num, mut den) = (RmI128::from(0), RmI128::from(0), RmU128::from(0));
        // SAFETY: all pointers are live and distinct.
        let status = unsafe {
            rm_numconv_nearest_fraction_of(
                x,
                m,
                &raw mut whole,
                &raw mut num,
                &raw mut den,
                null_mut(),
            )
        };
        assert_eq!(status, 0);
        let text = format!(
            "{},{}",
            shown(whole, RmU128::from(1)).trim_end_matches("/1"),
            shown(num, den).replace('/', ",")
        );
        assert_eq!(text, value, "{}", args[0]);
    }
    // Given all error fixtures, replay every row, including the three edge classes.
    let mut compared_edges = [false; 3];
    for (args, error, value, _) in rows("nearest_fraction_error") {
        assert!(error.is_empty());
        let x: f64 = args[0].parse().unwrap();
        let m: u64 = args[1].parse().unwrap();
        let want: f64 = value.parse().unwrap();
        let mut got = 0.0;
        // SAFETY: all pointers are live and distinct.
        let status = unsafe { rm_numconv_nearest_fraction_error(x, m, &raw mut got, null_mut()) };
        assert_eq!(status, 0);
        assert!(
            within_reference_ulp(got, want),
            "{args:?}: {got} != {want} (one reference ulp: {})",
            reference_ulp(want)
        );
        compared_edges[0] |= want == 0.0;
        compared_edges[1] |= want.is_subnormal();
        compared_edges[2] |= want != 0.0 && want.abs() < x.abs() * f64::EPSILON;
    }
    assert_eq!(compared_edges, [true; 3], "zero, subnormal, cancellation");
    for (args, _, value, _) in rows("write_feet_inches") {
        let x: f64 = args[0].parse().unwrap();
        let m: u64 = args[1].parse().unwrap();
        // SAFETY: all pointers are live and distinct.
        let got =
            words(|o, s, n| unsafe { rm_numconv_write_feet_inches(x, m, o, s, n, null_mut()) });
        assert_eq!(got.as_deref(), Ok(value), "{}", args[0]);
    }
}

#[test]
fn integer_functions_match_fixtures() {
    for (args, _, value, _) in rows("write_mixed") {
        let (n, d) = big(&format!("{}/{}", args[0], args[1]));
        // SAFETY: all pointers are live and distinct.
        let got = words(|o, s, k| unsafe { rm_numconv_write_mixed(n, d, o, s, k, null_mut()) });
        assert_eq!(got.as_deref(), Ok(value), "{}", args[0]);
        // SAFETY: all pointers are live and distinct.
        let plain =
            words(|o, s, k| unsafe { rm_numconv_write_fraction(n, d, o, s, k, null_mut()) });
        assert!(plain.is_ok());
    }
    for (args, _, value, _) in rows("is_terminating_decimal") {
        let d = RmU128::from(args[0].parse::<u128>().unwrap());
        let mut out = 9;
        // SAFETY: all pointers are live and distinct.
        let status = unsafe { rm_numconv_is_terminating_decimal(d, &raw mut out, null_mut()) };
        assert_eq!((status, out == 1), (0, value == "true"), "{}", args[0]);
    }
    for (args, _, value, _) in rows("decimal_digits_needed") {
        let d = RmU128::from(args[0].parse::<u128>().unwrap());
        let mut out = 0;
        // SAFETY: all pointers are live and distinct.
        let status = unsafe { rm_numconv_decimal_digits_needed(d, &raw mut out, null_mut()) };
        assert_eq!(
            (status, out.to_string().as_str()),
            (0, value),
            "{}",
            args[0]
        );
    }
    for (args, _, value, scale) in rows("fraction_to_decimal_text") {
        let (n, d) = big(&format!("{}/{}", args[0], args[1]));
        let digits: u32 = args[2].parse().unwrap();
        let mode = match args[3] {
            "half-even" => 0,
            "half-up" => 1,
            _ => 2,
        };
        let mut exact = 9;
        // SAFETY: all pointers are live and distinct.
        let got = words(|o, s, k| unsafe {
            rm_numconv_fraction_to_decimal_text(
                n,
                d,
                digits,
                mode,
                o,
                s,
                k,
                &raw mut exact,
                null_mut(),
            )
        });
        assert_eq!(got.as_deref(), Ok(value), "{args:?}");
        assert_eq!(exact == 1, scale == "exact", "{args:?}");
    }
    for (args, _, _, _) in rows("best_fraction").into_iter().take(20) {
        let x: f64 = args[0].parse().unwrap();
        let m: u64 = args[1].parse().unwrap();
        // SAFETY: all pointers are live and distinct.
        let exact = pair(|n, d, e| unsafe { rm_numconv_float_to_fraction_exact(x, n, d, e) });
        let (n, d) = big(&exact.unwrap());
        // SAFETY: all pointers are live and distinct.
        let best = pair(|a, b, e| unsafe { rm_numconv_best_fraction_exact(n, d, m, a, b, e) });
        // SAFETY: all pointers are live and distinct.
        let direct = pair(|a, b, e| unsafe { rm_numconv_best_fraction(x, m, a, b, e) });
        assert_eq!(best, direct, "{}", args[0]);
    }
}

#[test]
fn invalid_input_gives_status_and_detail() {
    let t = b"1/0";
    // SAFETY: all pointers are live and distinct.
    let got = pair(|n, d, e| unsafe { rm_numconv_parse_fraction(t.as_ptr(), t.len(), n, d, e) });
    assert_eq!(got, Err(1));
    // SAFETY: all pointers are live and distinct.
    let got = pair(|n, d, e| unsafe { rm_numconv_best_fraction(f64::NAN, 10, n, d, e) });
    assert_eq!(got, Err(1));
    let bad = [0xff_u8, 0xfe];
    // SAFETY: all pointers are live and distinct.
    let got = pair(|n, d, e| unsafe {
        rm_numconv_decimal_text_to_fraction(bad.as_ptr(), bad.len(), n, d, e)
    });
    assert_eq!(got, Err(1));
    // SAFETY: a null output pointer is reported, not written.
    let status =
        unsafe { rm_numconv_float_to_fraction_exact(0.5, null_mut(), null_mut(), null_mut()) };
    assert_eq!(status, 4);
    let mut needed = 0;
    let mut exact = 0;
    // SAFETY: all pointers are live and distinct.
    let status = unsafe {
        rm_numconv_fraction_to_decimal_text(
            RmI128::from(1),
            RmU128::from(3),
            2,
            7,
            null_mut(),
            0,
            &raw mut needed,
            &raw mut exact,
            null_mut(),
        )
    };
    assert_eq!(status, 1);
    let mut small = [0_u8; 2];
    // SAFETY: all pointers are live and distinct.
    let status = unsafe {
        rm_numconv_write_mixed(
            RmI128::from(3473),
            RmU128::from(26),
            small.as_mut_ptr(),
            small.len(),
            &raw mut needed,
            null_mut(),
        )
    };
    assert_eq!(status, 2);
}
