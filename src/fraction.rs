//! Exact fractions: decimals to fractions and back, the best fraction with a limited denominator,
//! mixed numbers and tape-measure fractions.
//!
//! A fraction is an `i128` numerator and a `u128` denominator, in lowest terms, with a denominator
//! of at least 1. A result that does not fit gives `Error::Overflow`, never a wrong value. The
//! functions use integers only; a `f64` is read bit by bit, so the crate needs no `libm`.
//!
//! The code is written from the equations of the continued-fraction theory (derived for this
//! crate); no source code of another library was read.
//!
//! The code is in `src/fraction/exact.rs`. This file only names the public items.

mod exact;

pub use exact::{
    Rounding, best_fraction, best_fraction_exact, best_fraction_text, decimal_digits_needed,
    decimal_text_to_fraction, float_to_fraction_exact, fraction_to_decimal_text,
    is_terminating_decimal, nearest_fraction_error, nearest_fraction_of, parse_fraction,
    write_feet_inches, write_fraction, write_mixed,
};
pub use exact::{
    best_fraction_f32, best_fraction_ratio, float_to_fraction_exact_f32,
    float_to_fraction_exact_ratio, nearest_fraction_error_f32, nearest_fraction_error_ratio,
    nearest_fraction_error_u, nearest_fraction_of_f32, nearest_fraction_of_ratio,
};
