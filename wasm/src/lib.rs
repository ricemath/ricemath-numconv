//! WebAssembly exports with two fixed buffers and no allocation.
//!
//! The host writes input text at `numconv_input_ptr` and reads output at `numconv_output_ptr`.
//! An export returns the output byte count, or the negative error kind:
//! -1 invalid input, -2 length, -3 overflow, -4 other. After an error the output holds
//! `argument`, a zero byte, and `reason` as UTF-8. Nothing is allocated, so no memory
//! stays in use after a call, also after an error.
use core::fmt::{self, Write};
use ricemath_numconv::{
    Error, parse_balanced_ternary, parse_cardinal, parse_negative_radix, parse_radix, roman,
    write_balanced_ternary, write_cardinal, write_negative_radix, write_ordinal,
    write_ordinal_number, write_radix,
};
use std::sync::{Mutex, PoisonError};

/// Size in bytes of the input buffer and of the output buffer.
pub const BUFFER_SIZE: usize = 2048;

static INPUT: Mutex<[u8; BUFFER_SIZE]> = Mutex::new([0; BUFFER_SIZE]);
static OUTPUT: Mutex<[u8; BUFFER_SIZE]> = Mutex::new([0; BUFFER_SIZE]);

struct Sink<'a> {
    bytes: &'a mut [u8],
    length: usize,
}

impl Write for Sink<'_> {
    fn write_str(&mut self, part: &str) -> fmt::Result {
        let end = self.length + part.len();
        self.bytes
            .get_mut(self.length..end)
            .ok_or(fmt::Error)?
            .copy_from_slice(part.as_bytes());
        self.length = end;
        Ok(())
    }
}

fn fail(error: Error, out: &mut [u8]) -> i32 {
    let mut sink = Sink {
        bytes: out,
        length: 0,
    };
    let kind = match error {
        Error::InvalidInput { name, reason } => {
            let _ = write!(sink, "{name}\0{reason}");
            1
        }
        Error::Length {
            name,
            expected,
            found,
        } => {
            let _ = write!(sink, "{name}\0length {found}, expected {expected}");
            2
        }
        Error::Overflow { function } => {
            let _ = write!(sink, "{function}\0the value does not fit");
            3
        }
        _ => {
            let _ = write!(sink, "internal\0the conversion failed");
            4
        }
    };
    -kind
}

fn run(work: impl FnOnce(&mut [u8]) -> Result<usize, Error>) -> i32 {
    let mut out = OUTPUT.lock().unwrap_or_else(PoisonError::into_inner);
    match work(&mut out[..]) {
        Ok(count) => i32::try_from(count).unwrap_or(0),
        Err(error) => fail(error, &mut out[..]),
    }
}

fn with_text<T>(length: usize, read: impl FnOnce(&str) -> Result<T, Error>) -> Result<T, Error> {
    let input = INPUT.lock().unwrap_or_else(PoisonError::into_inner);
    let bytes = input.get(..length).ok_or(Error::Length {
        name: "text",
        expected: BUFFER_SIZE,
        found: length,
    })?;
    let text = core::str::from_utf8(bytes).map_err(|_| Error::InvalidInput {
        name: "text",
        reason: "must contain UTF-8 text",
    })?;
    read(text)
}

fn text_length(text: Result<&str, Error>) -> Result<usize, Error> {
    text.map(str::len)
}

fn put_value(out: &mut [u8], value: i128) -> Result<usize, Error> {
    out.get_mut(..16)
        .ok_or(Error::Write)?
        .copy_from_slice(&value.to_le_bytes());
    Ok(16)
}

fn signed(high: i64, low: u64) -> i128 {
    (i128::from(high) << 64) | i128::from(low)
}

fn unsigned(high: u64, low: u64) -> u128 {
    (u128::from(high) << 64) | u128::from(low)
}

/// Address of the input buffer in linear memory.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_input_ptr() -> usize {
    INPUT
        .lock()
        .unwrap_or_else(PoisonError::into_inner)
        .as_ptr()
        .addr()
}

/// Address of the output buffer in linear memory.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_output_ptr() -> usize {
    OUTPUT
        .lock()
        .unwrap_or_else(PoisonError::into_inner)
        .as_ptr()
        .addr()
}

/// Size in bytes of each buffer.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_buffer_size() -> usize {
    BUFFER_SIZE
}

/// Roman numeral of `value`; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_roman(value: u32) -> i32 {
    run(|out| {
        let value = u16::try_from(value).map_err(|_| Error::InvalidInput {
            name: "value",
            reason: "must be from 1 to 3999",
        })?;
        let mut sink = Sink {
            bytes: out,
            length: 0,
        };
        roman::write_roman(value, &mut sink)?;
        Ok(sink.length)
    })
}

/// English cardinal name of a signed 128-bit value; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_cardinal(high: i64, low: u64) -> i32 {
    run(|out| text_length(write_cardinal(signed(high, low), out)))
}

/// English ordinal name of an unsigned 128-bit value; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_ordinal(high: u64, low: u64) -> i32 {
    run(|out| text_length(write_ordinal(unsigned(high, low), out)))
}

/// Ordinal digits such as "21st" of an unsigned 128-bit value; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_ordinal_number(high: u64, low: u64) -> i32 {
    run(|out| text_length(write_ordinal_number(unsigned(high, low), out)))
}

/// Digits of a signed 128-bit value in `base`; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_radix(high: i64, low: u64, base: u32) -> i32 {
    run(|out| text_length(write_radix(signed(high, low), base, out)))
}

/// Digits of a signed 128-bit value in the negative base of size `base`; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_negative_radix(high: i64, low: u64, base: u32) -> i32 {
    run(|out| text_length(write_negative_radix(signed(high, low), base, out)))
}

/// Balanced ternary of a signed 128-bit value; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_balanced_ternary(high: i64, low: u64) -> i32 {
    run(|out| text_length(write_balanced_ternary(signed(high, low), out)))
}

/// Reads `length` input bytes as a Roman numeral; output is a little-endian u16.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_parse_roman(length: usize) -> i32 {
    run(|out| {
        let value = with_text(length, roman::parse_roman)?;
        out.get_mut(..2)
            .ok_or(Error::Write)?
            .copy_from_slice(&value.to_le_bytes());
        Ok(2)
    })
}

/// Reads `length` input bytes as an English cardinal; output is a little-endian i128.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_parse_cardinal(length: usize) -> i32 {
    run(|out| put_value(out, with_text(length, parse_cardinal)?))
}

/// Reads `length` input bytes as digits in `base`; output is a little-endian i128.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_parse_radix(length: usize, base: u32) -> i32 {
    run(|out| put_value(out, with_text(length, |text| parse_radix(text, base))?))
}

/// Reads `length` input bytes as digits in a negative base; output is a little-endian i128.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_parse_negative_radix(length: usize, base: u32) -> i32 {
    run(|out| {
        put_value(
            out,
            with_text(length, |text| parse_negative_radix(text, base))?,
        )
    })
}

/// Reads `length` input bytes as balanced ternary; output is a little-endian i128.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_parse_balanced_ternary(length: usize) -> i32 {
    run(|out| put_value(out, with_text(length, parse_balanced_ternary)?))
}
