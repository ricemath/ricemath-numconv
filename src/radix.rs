//! Digits in positive bases, negative bases, and balanced ternary.

use crate::Error;

const TEXT: Error = Error::InvalidInput {
    name: "text",
    reason: "must contain digits permitted by the base and sign rule",
};

fn check_base(base: u32) -> Result<(), Error> {
    if (2..=36).contains(&base) {
        Ok(())
    } else {
        Err(Error::InvalidInput {
            name: "base",
            reason: "must be from 2 to 36",
        })
    }
}

fn signed(magnitude: u128, negative: bool, overflow: Error) -> Result<i128, Error> {
    if negative && magnitude == i128::MIN.unsigned_abs() {
        return Ok(i128::MIN);
    }
    let value = i128::try_from(magnitude).map_err(|_| overflow)?;
    Ok(if negative { -value } else { value })
}

/// Combines multiplication and addition before checking the signed bound.
fn step(value: i128, base: i128, digit: i128, overflow: Error) -> Result<i128, Error> {
    let negative = (value < 0) != (base < 0);
    let magnitude = value
        .unsigned_abs()
        .checked_mul(base.unsigned_abs())
        .ok_or(overflow)?;
    if negative == (digit < 0) {
        signed(
            magnitude
                .checked_add(digit.unsigned_abs())
                .ok_or(overflow)?,
            negative,
            overflow,
        )
    } else if magnitude >= digit.unsigned_abs() {
        signed(magnitude - digit.unsigned_abs(), negative, overflow)
    } else {
        signed(digit.unsigned_abs() - magnitude, !negative, overflow)
    }
}

fn digit(byte: u8, base: u32) -> Result<i128, Error> {
    let value = match byte {
        b'0'..=b'9' => byte - b'0',
        b'a'..=b'z' => byte - b'a' + 10,
        b'A'..=b'Z' => byte - b'A' + 10,
        _ => return Err(TEXT),
    };
    if u32::from(value) < base {
        Ok(i128::from(value))
    } else {
        Err(TEXT)
    }
}

fn symbol(value: u128) -> Result<u8, Error> {
    let value = u8::try_from(value).map_err(|_| TEXT)?;
    Ok(if value < 10 {
        b'0' + value
    } else {
        b'a' + value - 10
    })
}

/// Writes reversed digits only after checking the complete output length.
fn copy_digits<'a>(digits: &[u8], out: &'a mut [u8]) -> Result<&'a str, Error> {
    let short = Error::Length {
        name: "out",
        expected: digits.len(),
        found: out.len(),
    };
    let target = out.get_mut(..digits.len()).ok_or(short)?;
    for (slot, byte) in target.iter_mut().zip(digits.iter().rev()) {
        *slot = *byte;
    }
    core::str::from_utf8(target).map_err(|_| Error::InvalidInput {
        name: "out",
        reason: "must contain UTF-8 text",
    })
}

fn push(digits: &mut [u8], length: &mut usize, byte: u8) -> Result<(), Error> {
    let slot = digits.get_mut(*length).ok_or(Error::Overflow {
        function: "radix digits",
    })?;
    *slot = byte;
    *length += 1;
    Ok(())
}

/// Writes a whole number in a base from 2 through 36, with digits `0-9` and `a-z`.
/// Negative values have a leading `-`. Zero is `0`. Use it to print binary, octal or hexadecimal numbers.
///
/// # How it fits
/// [`parse_radix`] reads the text back. For a negative base use [`write_negative_radix`].
/// For signed digits in base 3 use [`write_balanced_ternary`].
///
/// The value is dimensionless.
///
/// # Ranges
/// `value` is any `i128`, from -170141183460469231731687303715884105728 through 170141183460469231731687303715884105727 (-2^127 through 2^127 - 1). `base` is 2 through 36. `out` needs 129 bytes for the longest result (base 2, with a sign).
///
/// # Errors
/// Returns `InvalidInput` for `base` outside 2 through 36, or `Length` for a
/// short `out`. Each error leaves `out` unchanged.
///
/// # Examples
/// ```
/// use ricemath_numconv::write_radix;
/// let mut out = [0; 129];
/// assert_eq!(write_radix(-255, 16, &mut out)?, "-ff");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/radix.md#write_radix`
/// - Status: complete
pub fn write_radix(value: i128, base: u32, out: &mut [u8]) -> Result<&str, Error> {
    check_base(base)?;
    let mut digits = [0; 129];
    let mut length = 0;
    let mut magnitude = value.unsigned_abs();
    loop {
        push(
            &mut digits,
            &mut length,
            symbol(magnitude % u128::from(base))?,
        )?;
        magnitude /= u128::from(base);
        if magnitude == 0 {
            break;
        }
    }
    if value < 0 {
        push(&mut digits, &mut length, b'-')?;
    }
    copy_digits(digits.get(..length).ok_or(TEXT)?, out)
}

/// Reads digits in a base from 2 through 36 and gives the number, for example `-FF` in base 16 gives -255.
/// Letters can be upper or lower case.
/// A leading `-` and leading zeroes are accepted. A `+`, spaces, separators,
/// and an empty digit sequence are rejected.
///
/// # How it fits
/// It is the inverse of [`write_radix`]. For a negative base use [`parse_negative_radix`].
///
/// The value is dimensionless.
///
/// # Ranges
/// `text` is digits in `base`, which is 2 through 36. The result is an `i128` from -170141183460469231731687303715884105728 through 170141183460469231731687303715884105727; a value outside this range gives `Overflow`.
///
/// # Errors
/// Returns `InvalidInput` naming `base` or `text` for an invalid argument.
/// Returns `Overflow` if the value does not fit in `i128`.
///
/// # Examples
/// ```
/// use ricemath_numconv::parse_radix;
/// assert_eq!(parse_radix("-FF", 16)?, -255);
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/radix.md#parse_radix`
/// - Status: complete
pub fn parse_radix(text: &str, base: u32) -> Result<i128, Error> {
    check_base(base)?;
    let negative = text.starts_with('-');
    let digits = text.strip_prefix('-').unwrap_or(text);
    if digits.is_empty() {
        return Err(TEXT);
    }
    let overflow = Error::Overflow {
        function: "parse_radix",
    };
    let mut magnitude = 0_u128;
    for byte in digits.bytes() {
        let next = digit(byte, base)?.unsigned_abs();
        magnitude = magnitude
            .checked_mul(u128::from(base))
            .and_then(|value| value.checked_add(next))
            .ok_or(overflow)?;
    }
    signed(magnitude, negative, overflow)
}

/// Writes a whole number in the [negative base](https://en.wikipedia.org/wiki/Negative_base) `-base`,
/// where `base` is 2 through 36, with no minus sign. The signless form is unique.
/// Digits are `0-9` and `a-z`. There are no leading zeroes, except for zero itself.
///
/// # How it fits
/// [`parse_negative_radix`] reads the text back. For a normal base use [`write_radix`].
///
/// The value is dimensionless.
///
/// # Ranges
/// `value` is any `i128`, from -170141183460469231731687303715884105728 through 170141183460469231731687303715884105727. `base` is 2 through 36. `out` needs 129 bytes for the longest result.
///
/// # Errors
/// Returns `InvalidInput` for `base` outside 2 through 36, or `Length` for a
/// short `out`. Each error leaves `out` unchanged.
///
/// # Examples
/// ```
/// use ricemath_numconv::write_negative_radix;
/// let mut out = [0; 129];
/// assert_eq!(write_negative_radix(-9, 2, &mut out)?, "1011");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/radix.md#write_negative_radix`
/// - Status: complete
/// - Source: Negative base (locator: missing; not read), role see-also.
pub fn write_negative_radix(mut value: i128, base: u32, out: &mut [u8]) -> Result<&str, Error> {
    check_base(base)?;
    let base = i128::from(base);
    let mut digits = [0; 129];
    let mut length = 0;
    loop {
        let remainder = value.rem_euclid(base);
        push(&mut digits, &mut length, symbol(remainder.unsigned_abs())?)?;
        value = -value.div_euclid(base);
        if value == 0 {
            break;
        }
    }
    copy_digits(digits.get(..length).ok_or(TEXT)?, out)
}

/// Reads signless digits in the negative base `-base` and gives the number, where `base` is 2 through 36.
/// For example `1011` in base -2 gives -9.
/// Letters can be upper or lower case. Leading zeroes are accepted.
/// Signs, spaces, separators, and empty text are rejected.
///
/// # How it fits
/// It is the inverse of [`write_negative_radix`]. The sign is in the digits, so the text has no `-`.
///
/// The value is dimensionless.
///
/// # Ranges
/// `text` is signless digits in `-base`, with `base` 2 through 36. The result is an `i128` from -170141183460469231731687303715884105728 through 170141183460469231731687303715884105727; a value outside this range gives `Overflow`.
///
/// # Errors
/// Returns `InvalidInput` naming `base` or `text` for an invalid argument.
/// Returns `Overflow` if the value does not fit in `i128`.
///
/// # Examples
/// ```
/// use ricemath_numconv::parse_negative_radix;
/// assert_eq!(parse_negative_radix("1011", 2)?, -9);
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/radix.md#parse_negative_radix`
/// - Status: complete
/// - Source: Negative base (locator: missing; not read), role see-also.
pub fn parse_negative_radix(text: &str, base: u32) -> Result<i128, Error> {
    check_base(base)?;
    if text.is_empty() {
        return Err(TEXT);
    }
    let overflow = Error::Overflow {
        function: "parse_negative_radix",
    };
    let mut value = 0;
    for byte in text.bytes() {
        value = step(value, -i128::from(base), digit(byte, base)?, overflow)?;
    }
    Ok(value)
}

/// Writes a whole number in [balanced ternary](https://en.wikipedia.org/wiki/Balanced_ternary):
/// base 3 with digits `-`, `0`, and `+`, worth -1, 0, and 1. For example 2 is `+-`.
/// There are no leading zeroes, except for zero itself. There is no sign prefix.
///
/// # How it fits
/// [`parse_balanced_ternary`] reads the text back. For ordinary digits use [`write_radix`] with base 3.
///
/// The value is dimensionless.
///
/// # Ranges
/// `value` is any `i128`, from -170141183460469231731687303715884105728 through 170141183460469231731687303715884105727. `out` needs 81 bytes for the longest result.
///
/// # Errors
/// Returns `Length` for a short `out` and leaves `out` unchanged.
///
/// # Examples
/// ```
/// use ricemath_numconv::write_balanced_ternary;
/// let mut out = [0; 129];
/// assert_eq!(write_balanced_ternary(2, &mut out)?, "+-");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/radix.md#write_balanced_ternary`
/// - Status: complete
/// - Source: Balanced ternary (locator: missing; not read), role see-also.
pub fn write_balanced_ternary(mut value: i128, out: &mut [u8]) -> Result<&str, Error> {
    let mut digits = [0; 129];
    let mut length = 0;
    loop {
        let remainder = value.rem_euclid(3);
        value = value.div_euclid(3);
        let byte = match remainder {
            0 => b'0',
            1 => b'+',
            _ => {
                value += 1;
                b'-'
            }
        };
        push(&mut digits, &mut length, byte)?;
        if value == 0 {
            break;
        }
    }
    copy_digits(digits.get(..length).ok_or(TEXT)?, out)
}

/// Reads balanced ternary text and gives the number, for example `+-` gives 2.
/// The digits are `-`, `0`, and `+`, worth -1, 0, and 1.
/// Leading zeroes are accepted. Empty text and all other bytes are rejected.
///
/// # How it fits
/// It is the inverse of [`write_balanced_ternary`]. Unlike [`parse_radix`], it reads `-` as a digit,
/// not as a sign.
///
/// The value is dimensionless.
///
/// # Ranges
/// `text` is balanced ternary digits. The result is an `i128` from -170141183460469231731687303715884105728 through 170141183460469231731687303715884105727; a value outside this range gives `Overflow`.
///
/// # Errors
/// Returns `InvalidInput` naming `text` for invalid text, or `Overflow` if the
/// value does not fit in `i128`.
///
/// # Examples
/// ```
/// use ricemath_numconv::parse_balanced_ternary;
/// assert_eq!(parse_balanced_ternary("+-")?, 2);
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/radix.md#parse_balanced_ternary`
/// - Status: complete
/// - Source: Balanced ternary (locator: missing; not read), role see-also.
pub fn parse_balanced_ternary(text: &str) -> Result<i128, Error> {
    if text.is_empty() {
        return Err(TEXT);
    }
    let overflow = Error::Overflow {
        function: "parse_balanced_ternary",
    };
    let mut value = 0;
    for byte in text.bytes() {
        let digit = match byte {
            b'-' => -1,
            b'0' => 0,
            b'+' => 1,
            _ => return Err(TEXT),
        };
        value = step(value, 3, digit, overflow)?;
    }
    Ok(value)
}
