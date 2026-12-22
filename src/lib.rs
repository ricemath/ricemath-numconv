//! Numbers as text and back: Roman numerals, English words for cardinal and ordinal numbers, and digits in any base from 2 to 36, in a negative base and in balanced ternary. `no_std`, no allocation.
//!
//! The seed has `roman::{write_roman, parse_roman}`. `PLAN.md` lists the functions that follow.
#![no_std]
#![forbid(unsafe_code)]

mod error;
pub mod parse;
pub mod radix;
pub mod roman;
pub mod words;

pub use error::Error;
pub use parse::parse_cardinal;
pub use radix::{
    parse_balanced_ternary, parse_negative_radix, parse_radix, write_balanced_ternary,
    write_negative_radix, write_radix,
};
pub use words::{write_cardinal, write_ordinal, write_ordinal_number};
