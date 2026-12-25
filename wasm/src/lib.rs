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

/// Writes a fraction as a little-endian i128 numerator and u128 denominator (32 bytes).
fn put_fraction(out: &mut [u8], value: (i128, u128)) -> Result<usize, Error> {
    let target = out.get_mut(..32).ok_or(Error::Write)?;
    let (num, den) = target.split_at_mut(16);
    num.copy_from_slice(&value.0.to_le_bytes());
    den.copy_from_slice(&value.1.to_le_bytes());
    Ok(32)
}

/// A limit or a denominator is a `u64` that the host sends as a BigInt.
const fn rounding_of(code: u32) -> Result<ricemath_numconv::fraction::Rounding, Error> {
    use ricemath_numconv::fraction::Rounding;
    match code {
        0 => Ok(Rounding::HalfEven),
        1 => Ok(Rounding::HalfUp),
        2 => Ok(Rounding::TowardZero),
        _ => Err(Error::InvalidInput {
            name: "rounding",
            reason: "must be 0, 1 or 2",
        }),
    }
}

/// Exact fraction of the decimal text in `length` input bytes; output is 32 bytes (num, den).
#[unsafe(no_mangle)]
pub extern "C" fn numconv_decimal_text_to_fraction(length: usize) -> i32 {
    run(|out| {
        let value = with_text(length, ricemath_numconv::fraction::decimal_text_to_fraction)?;
        put_fraction(out, value)
    })
}

/// Exact fraction of a double; output is 32 bytes (num, den).
#[unsafe(no_mangle)]
pub extern "C" fn numconv_float_to_fraction_exact(x: f64) -> i32 {
    run(|out| put_fraction(out, ricemath_numconv::fraction::float_to_fraction_exact(x)?))
}

/// Best fraction of a double with a denominator of at most `max_denominator`; output is 32 bytes.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_best_fraction(x: f64, max_denominator: u64) -> i32 {
    run(|out| {
        put_fraction(
            out,
            ricemath_numconv::fraction::best_fraction(x, max_denominator)?,
        )
    })
}

/// Best fraction of `num / den` with a denominator of at most `max_denominator`; output is 32 bytes.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_best_fraction_exact(
    num_high: i64,
    num_low: u64,
    den_high: u64,
    den_low: u64,
    max_denominator: u64,
) -> i32 {
    run(|out| {
        let value = ricemath_numconv::fraction::best_fraction_exact(
            signed(num_high, num_low),
            unsigned(den_high, den_low),
            max_denominator,
        )?;
        put_fraction(out, value)
    })
}

/// Best fraction of the decimal text in `length` input bytes; output is 32 bytes.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_best_fraction_text(length: usize, max_denominator: u64) -> i32 {
    run(|out| {
        let value = with_text(length, |text| {
            ricemath_numconv::fraction::best_fraction_text(text, max_denominator)
        })?;
        put_fraction(out, value)
    })
}

/// Nearest multiple of `1 / denominator`; output is whole (i128), num (i128), den (u128), 48 bytes.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_nearest_fraction_of(x: f64, denominator: u64) -> i32 {
    run(|out| {
        let (whole, num, den) = ricemath_numconv::fraction::nearest_fraction_of(x, denominator)?;
        let target = out.get_mut(..48).ok_or(Error::Write)?;
        let (first, rest) = target.split_at_mut(16);
        let (second, third) = rest.split_at_mut(16);
        first.copy_from_slice(&whole.to_le_bytes());
        second.copy_from_slice(&num.to_le_bytes());
        third.copy_from_slice(&den.to_le_bytes());
        Ok(48)
    })
}

/// Error of the nearest multiple of `1 / denominator`; output is a little-endian f64.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_nearest_fraction_error(x: f64, denominator: u64) -> i32 {
    run(|out| {
        let value = ricemath_numconv::fraction::nearest_fraction_error(x, denominator)?;
        out.get_mut(..8)
            .ok_or(Error::Write)?
            .copy_from_slice(&value.to_le_bytes());
        Ok(8)
    })
}

/// Mixed number text such as "2 5/16"; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_mixed(
    num_high: i64,
    num_low: u64,
    den_high: u64,
    den_low: u64,
) -> i32 {
    run(|out| {
        let num = signed(num_high, num_low);
        let den = unsigned(den_high, den_low);
        text_length(ricemath_numconv::fraction::write_mixed(num, den, out))
    })
}

/// Fraction text such as "37/16"; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_fraction(
    num_high: i64,
    num_low: u64,
    den_high: u64,
    den_low: u64,
) -> i32 {
    run(|out| {
        let num = signed(num_high, num_low);
        let den = unsigned(den_high, den_low);
        text_length(ricemath_numconv::fraction::write_fraction(num, den, out))
    })
}

/// Reads `length` input bytes as a fraction or a mixed number; output is 32 bytes (num, den).
#[unsafe(no_mangle)]
pub extern "C" fn numconv_parse_fraction(length: usize) -> i32 {
    run(|out| {
        let value = with_text(length, ricemath_numconv::fraction::parse_fraction)?;
        put_fraction(out, value)
    })
}

/// One byte: 1 when the decimal form of `1 / den` ends, else 0.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_is_terminating_decimal(den_high: u64, den_low: u64) -> i32 {
    run(|out| {
        let yes = ricemath_numconv::fraction::is_terminating_decimal(unsigned(den_high, den_low));
        *out.first_mut().ok_or(Error::Write)? = u8::from(yes);
        Ok(1)
    })
}

/// Decimal places of `1 / den`; output is a little-endian u32.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_decimal_digits_needed(den_high: u64, den_low: u64) -> i32 {
    run(|out| {
        let value = ricemath_numconv::fraction::decimal_digits_needed(unsigned(den_high, den_low))?;
        out.get_mut(..4)
            .ok_or(Error::Write)?
            .copy_from_slice(&value.to_le_bytes());
        Ok(4)
    })
}

/// Decimal text of `num / den`; output is one byte (1 when exact) and then the text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_fraction_to_decimal_text(
    num_high: i64,
    num_low: u64,
    den_high: u64,
    den_low: u64,
    digits: u32,
    rounding: u32,
) -> i32 {
    run(|out| {
        let rounding = rounding_of(rounding)?;
        let (first, rest) = out.split_first_mut().ok_or(Error::Write)?;
        let (text, exact) = ricemath_numconv::fraction::fraction_to_decimal_text(
            signed(num_high, num_low),
            unsigned(den_high, den_low),
            digits,
            rounding,
            rest,
        )?;
        *first = u8::from(exact);
        Ok(text.len() + 1)
    })
}

/// Feet and inches text such as `2' 0"`; output is text.
#[unsafe(no_mangle)]
pub extern "C" fn numconv_write_feet_inches(total_inches: f64, denominator: u64) -> i32 {
    run(|out| {
        text_length(ricemath_numconv::fraction::write_feet_inches(
            total_inches,
            denominator,
            out,
        ))
    })
}
