//! Numbers as text and back: Roman numerals, English words for cardinal and ordinal numbers, and digits in any base from 2 to 36, in a negative base and in balanced ternary. `no_std`, no allocation.
//!
//! The `_f32` forms take `f32`. The `_ratio` forms take integers and exact ratios ([`ExactNumber`]).
//!
//! The seed has `roman::{write_roman, parse_roman}`. `PLAN.md` lists the functions that follow.
//!
//! For a system without the standard library, use this dependency line in `Cargo.toml`:
//!
//! ```toml
//! ricemath-numconv = { version = "0.1.0", default-features = false }
//! ```
//!
//! The `std` feature enables the `std` library; the crate does not use it internally. No other selectable features are defined.
#![no_std]
#![forbid(unsafe_code)]

mod error;
pub mod fraction;
mod number;
mod numeric_slope;
pub mod parse;
pub mod radix;
pub mod roman;
pub mod words;

pub use error::Error;
pub use fraction::{
    Rounding, best_fraction, best_fraction_exact, best_fraction_f32, best_fraction_ratio,
    best_fraction_text, decimal_digits_needed, decimal_text_to_fraction, float_to_fraction_exact,
    float_to_fraction_exact_f32, float_to_fraction_exact_ratio, fraction_to_decimal_text,
    is_terminating_decimal, nearest_fraction_error, nearest_fraction_error_f32,
    nearest_fraction_error_ratio, nearest_fraction_error_u, nearest_fraction_of,
    nearest_fraction_of_f32, nearest_fraction_of_ratio, parse_fraction, write_feet_inches,
    write_fraction, write_mixed,
};
pub use number::{ExactNumber, Fraction};
pub use parse::parse_cardinal;
pub use radix::{
    parse_balanced_ternary, parse_negative_radix, parse_radix, write_balanced_ternary,
    write_negative_radix, write_radix,
};
pub use words::{write_cardinal, write_ordinal, write_ordinal_number};
