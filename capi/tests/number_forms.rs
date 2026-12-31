//! Number form coverage and checked input conversion at the C boundary.
use core::ptr::null_mut;
use ricemath_numconv_capi::*;

#[test]
fn rounded_integer_rejects_loss() {
    let mut out = RmRatio { num: 7, den: 9 };
    // SAFETY: out is writable and detail is optional.
    let status = unsafe {
        rm_numconv_best_fraction_i64(9_007_199_254_740_993, 10, &raw mut out, null_mut())
    };
    assert_ne!(status, 0);
    assert_eq!(out, RmRatio { num: 7, den: 9 });
}

#[test]
fn index_has_exact_c_coverage() {
    let header = include_str!("../include/ricemath_numconv.h");
    let source = include_str!("../src/generated/number_forms.rs");
    let examples = include_str!("generated_number_forms.rs");
    for line in include_str!("../../docs/number-forms.tsv").lines().skip(1) {
        let cells: Vec<_> = line.split('\t').collect();
        let name = cells[1];
        for (column, suffix) in [(3, "f32"), (5, "ratio"), (6, "i64")] {
            let export = format!("rm_numconv_{name}_{suffix}(");
            let exists = cells[column] != "-";
            assert_eq!(header.contains(&export), exists, "header: {export}");
            assert_eq!(source.contains(&export), exists, "source: {export}");
            assert_eq!(
                examples.contains(&format!("fn {name}_{suffix}_example()")),
                exists
            );
        }
    }
}

macro_rules! check_ratio {
    ($integer:ident, $ratio:ident $(, $limit:expr)?) => {{
        let sentinel = RmRatio { num: 7, den: 9 };
        let mut out = sentinel;
        for value in [9_007_199_254_740_993, -9_007_199_254_740_993] {
            // SAFETY: out is writable and detail is optional.
            let status = unsafe { $integer(value, $($limit,)? &raw mut out, null_mut()) };
            assert_eq!(status, 1);
            assert_eq!(out, sentinel);
        }
        for value in [
            RmRatio { num: 1, den: 0 },
            RmRatio { num: 9_007_199_254_740_993, den: 1 },
            RmRatio { num: 18_014_398_509_481_986, den: 2 },
        ] {
            // SAFETY: out is writable and detail is optional.
            let status = unsafe { $ratio(value, $($limit,)? &raw mut out, null_mut()) };
            assert_eq!(status, 1);
            assert_eq!(out, sentinel);
        }
        // SAFETY: null outputs are checked and never written.
        let status = unsafe { $ratio(RmRatio { num: 1, den: 2 }, $($limit,)? null_mut(), null_mut()) };
        assert_eq!(status, 4);
    }};
}

#[test]
fn float_exact_checks_integers_and_zero_denominators() {
    check_ratio!(
        rm_numconv_float_to_fraction_exact_i64,
        rm_numconv_float_to_fraction_exact_ratio
    );
}

#[test]
fn best_checks_integers_and_zero_denominators() {
    check_ratio!(
        rm_numconv_best_fraction_i64,
        rm_numconv_best_fraction_ratio,
        10
    );
}

#[test]
fn nearest_checks_integers_and_zero_denominators() {
    check_ratio!(
        rm_numconv_nearest_fraction_of_i64,
        rm_numconv_nearest_fraction_of_ratio,
        16
    );
}

#[test]
fn error_checks_integers_and_zero_denominators() {
    check_ratio!(
        rm_numconv_nearest_fraction_error_i64,
        rm_numconv_nearest_fraction_error_ratio,
        16
    );
}

#[test]
fn exact_results_are_reduced_or_report_overflow_without_writing() {
    let mut out = RmRatio { num: 7, den: 9 };
    // SAFETY: out is writable and detail is optional.
    let status = unsafe {
        rm_numconv_float_to_fraction_exact_ratio(
            RmRatio { num: 6, den: -8 },
            &raw mut out,
            null_mut(),
        )
    };
    assert_eq!((status, out), (0, RmRatio { num: -3, den: 4 }));
    let sentinel = out;
    // This exact double fraction needs a denominator larger than i64::MAX.
    // SAFETY: out is writable and detail is optional.
    let status = unsafe {
        rm_numconv_float_to_fraction_exact_ratio(
            RmRatio {
                num: 1,
                den: i64::MAX,
            },
            &raw mut out,
            null_mut(),
        )
    };
    assert_eq!((status, out), (3, sentinel));
    // SAFETY: out is writable and detail is optional.
    let status = unsafe { rm_numconv_best_fraction_i64(i64::MIN, 10, &raw mut out, null_mut()) };
    assert_eq!(
        (status, out),
        (
            0,
            RmRatio {
                num: i64::MIN,
                den: 1
            }
        )
    );
    // SAFETY: out is writable and detail is optional.
    let status = unsafe {
        rm_numconv_float_to_fraction_exact_ratio(
            RmRatio {
                num: i64::MIN,
                den: -1,
            },
            &raw mut out,
            null_mut(),
        )
    };
    assert_eq!(
        (status, out),
        (
            3,
            RmRatio {
                num: i64::MIN,
                den: 1
            }
        )
    );
}

#[test]
fn single_precision_rejects_values_above_its_range() {
    // Parsing 1e39 as float gives infinity, as does a C double-to-float conversion.
    let above: f32 = "1e39".parse().unwrap();
    let (mut num, mut den, mut whole, mut error) =
        (RmI128::from(7), RmU128::from(9), RmI128::from(11), 13.0_f32);
    // SAFETY: all outputs are writable and disjoint.
    let status = unsafe {
        rm_numconv_float_to_fraction_exact_f32(above, &raw mut num, &raw mut den, null_mut())
    };
    assert_ne!(status, 0);
    // SAFETY: all outputs are writable and disjoint.
    let status =
        unsafe { rm_numconv_best_fraction_f32(above, 10, &raw mut num, &raw mut den, null_mut()) };
    assert_ne!(status, 0);
    // SAFETY: all outputs are writable and disjoint.
    let status = unsafe {
        rm_numconv_nearest_fraction_of_f32(
            above,
            16,
            &raw mut whole,
            &raw mut num,
            &raw mut den,
            null_mut(),
        )
    };
    assert_ne!(status, 0);
    // SAFETY: all outputs are writable and disjoint.
    let status =
        unsafe { rm_numconv_nearest_fraction_error_f32(above, 16, &raw mut error, null_mut()) };
    assert_ne!(status, 0);
    assert_eq!(
        (num, den.low, whole, error.to_bits()),
        (RmI128::from(7), 9, RmI128::from(11), 13.0_f32.to_bits())
    );
}
