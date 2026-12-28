//! Numbers as text and back: Roman numerals, English words for cardinal and ordinal numbers, and digits in any base from 2 to 36, in a negative base and in balanced ternary. `no_std`, no allocation.
//!
//! The seed has `roman::{write_roman, parse_roman}`. `PLAN.md` lists the functions that follow.
//!
//! For a system without the standard library, use this dependency line in `Cargo.toml`:
//!
//! ```toml
//! ricemath-numconv = { version = "0.1.0", default-features = false }
//! ```
//!
//! The default `std` feature enables implementations of the standard library error traits for the crate's error type. No other selectable features are defined.
#![no_std]
#![forbid(unsafe_code)]

mod error;
pub mod fraction;
pub mod parse;
pub mod radix;
pub mod roman;
pub mod words;

pub use error::Error;
pub use fraction::{
    Rounding, best_fraction, best_fraction_exact, best_fraction_text, decimal_digits_needed,
    decimal_text_to_fraction, float_to_fraction_exact, fraction_to_decimal_text,
    is_terminating_decimal, nearest_fraction_error, nearest_fraction_of, parse_fraction,
    write_feet_inches, write_fraction, write_mixed,
};
pub use parse::parse_cardinal;
pub use radix::{
    parse_balanced_ternary, parse_negative_radix, parse_radix, write_balanced_ternary,
    write_negative_radix, write_radix,
};
pub use words::{write_cardinal, write_ordinal, write_ordinal_number};
