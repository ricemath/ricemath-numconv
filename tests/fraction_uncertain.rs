//! Measured rounding residuals and reasons for discrete fraction results.

use num_core::measured::Measured;
use ricemath_numconv::{nearest_fraction_error, nearest_fraction_error_u};

#[test]
fn residual_uncertainty_matches_the_unit_analytic_derivative() {
    for value in [-2.3, -0.125, 0.0, 0.125, 2.3] {
        for std_dev in [0.0, 1e-6, 1e-3] {
            let measured = Measured::new(value, std_dev).unwrap();
            let result = nearest_fraction_error_u(measured, 16).unwrap();
            assert_eq!(
                result.value.to_bits(),
                nearest_fraction_error(value, 16).unwrap().to_bits()
            );
            assert!((result.std_dev - std_dev).abs() <= 1e-6 * std_dev);
        }
    }
}

#[test]
fn rounding_jumps_have_no_slope_but_exact_inputs_keep_the_plain_value() {
    for value in [-0.09375, -0.03125, 0.03125, 0.09375] {
        assert!(nearest_fraction_error_u(Measured::new(value, 0.001).unwrap(), 16).is_err());
        let result = nearest_fraction_error_u(Measured::exact(value), 16).unwrap();
        assert_eq!(
            result.value.to_bits(),
            nearest_fraction_error(value, 16).unwrap().to_bits()
        );
        assert_eq!(result.std_dev.to_bits(), 0.0_f64.to_bits());
    }
}

#[test]
fn measured_residual_preserves_plain_errors() {
    for (value, denominator) in [(f64::NAN, 16), (f64::INFINITY, 16), (1.0, 0), (f64::MAX, 1)] {
        assert_eq!(
            nearest_fraction_error_u(Measured::exact(value), denominator),
            Err(nearest_fraction_error(value, denominator).unwrap_err()),
        );
    }
}

#[test]
fn integer_fraction_fields_have_explicit_uncertainty_reasons() {
    let list = include_str!("../docs/number-forms/fraction/exact.tsv");
    for name in [
        "float_to_fraction_exact",
        "best_fraction",
        "nearest_fraction_of",
    ] {
        let row = list
            .lines()
            .find(|row| row.split('\t').next() == Some(name))
            .unwrap();
        assert!(
            row.contains("uncertain: the result has integer fraction fields"),
            "{row}"
        );
    }
}

#[test]
fn steps_that_alias_the_rounding_grid_do_not_report_zero_uncertainty() {
    let result = nearest_fraction_error_u(Measured::new(10_000_000_000.0, 0.001).unwrap(), 16);
    assert!(result.is_err());
}
