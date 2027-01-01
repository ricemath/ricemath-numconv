//! English number names in the short scale, without `and`.

use crate::Error;

const SMALL: [&str; 20] = [
    "zero",
    "one",
    "two",
    "three",
    "four",
    "five",
    "six",
    "seven",
    "eight",
    "nine",
    "ten",
    "eleven",
    "twelve",
    "thirteen",
    "fourteen",
    "fifteen",
    "sixteen",
    "seventeen",
    "eighteen",
    "nineteen",
];
const TENS: [&str; 10] = [
    "", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety",
];
const SCALES: [&str; 12] = [
    "thousand",
    "million",
    "billion",
    "trillion",
    "quadrillion",
    "quintillion",
    "sextillion",
    "septillion",
    "octillion",
    "nonillion",
    "decillion",
    "undecillion",
];

type Emit<'a> = dyn FnMut(&str) -> Result<(), Error> + 'a;

/// Emits one word, with an ordinal ending if this is the last word.
fn word(text: &str, ordinal: bool, emit: &mut Emit<'_>) -> Result<(), Error> {
    if !ordinal {
        return emit(text);
    }
    let special = match text {
        "one" => Some("first"),
        "two" => Some("second"),
        "three" => Some("third"),
        "five" => Some("fifth"),
        "eight" => Some("eighth"),
        "nine" => Some("ninth"),
        "twelve" => Some("twelfth"),
        _ => None,
    };
    if let Some(ending) = special {
        emit(ending)
    } else if let Some(stem) = text.strip_suffix('y') {
        emit(stem)?;
        emit("ieth")
    } else {
        emit(text)?;
        emit("th")
    }
}

/// Emits a group below one thousand. Table indices follow from the remainders.
fn group(mut value: u128, ordinal: bool, emit: &mut Emit<'_>) -> Result<(), Error> {
    if value >= 100 {
        let hundreds = usize::try_from(value / 100).unwrap_or(0);
        emit(SMALL.get(hundreds).copied().unwrap_or(""))?;
        emit(" ")?;
        value %= 100;
        word("hundred", ordinal && value == 0, emit)?;
        if value == 0 {
            return Ok(());
        }
        emit(" ")?;
    }
    if value >= 20 {
        let tens = usize::try_from(value / 10).unwrap_or(0);
        word(
            TENS.get(tens).copied().unwrap_or(""),
            ordinal && value % 10 == 0,
            emit,
        )?;
        value %= 10;
        if value == 0 {
            return Ok(());
        }
        emit("-")?;
    }
    let units = usize::try_from(value).unwrap_or(0);
    word(SMALL.get(units).copied().unwrap_or(""), ordinal, emit)
}

/// Emits nonzero groups from the largest scale to the units.
fn number(mut value: u128, ordinal: bool, emit: &mut Emit<'_>) -> Result<(), Error> {
    let mut size = 10_u128.pow(36);
    for scale in SCALES.iter().rev() {
        let leading = value / size;
        value %= size;
        if leading != 0 {
            group(leading, false, emit)?;
            emit(" ")?;
            word(scale, ordinal && value == 0, emit)?;
            if value == 0 {
                return Ok(());
            }
            emit(" ")?;
        }
        size /= 1000;
    }
    group(value, ordinal, emit)
}

/// Counts first, so a short output slice stays unchanged.
fn buffered(
    out: &mut [u8],
    mut render: impl FnMut(&mut Emit<'_>) -> Result<(), Error>,
) -> Result<&str, Error> {
    let mut length = 0;
    render(&mut |part| {
        length += part.len();
        Ok(())
    })?;
    let found = out.len();
    let short = Error::Length {
        name: "out",
        expected: length,
        found,
    };
    let target = out.get_mut(..length).ok_or(short)?;
    let mut position = 0;
    render(&mut |part| {
        let end = position + part.len();
        target
            .get_mut(position..end)
            .ok_or(short)?
            .copy_from_slice(part.as_bytes());
        position = end;
        Ok(())
    })?;
    core::str::from_utf8(target).map_err(|_| Error::InvalidInput {
        name: "out",
        reason: "must contain UTF-8 text",
    })
}

/// Writes a whole number in English words, for example `minus one hundred twenty-one`.
/// Use it when a person must read the number as text.
/// This is the English cardinal name of any `i128`, including its smallest value.
/// Uses short scale names through undecillion, hyphens, and no `and`.
/// Returns the written part of `out`. Bytes after that part do not change.
///
/// # How it fits
/// [`crate::parse_cardinal`] reads this text back. For "first" and "second" use [`write_ordinal`].
/// For "21st" use [`write_ordinal_number`]. The names follow the
/// [short scale](https://en.wikipedia.org/wiki/Long_and_short_scales).
///
/// # Ranges
/// `value` is any `i128`, from `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1).
/// The value is dimensionless.
///
/// # Errors
/// Returns [`Error::Length`] with name `out` and the required byte length if
/// `out` is too short. The buffer stays unchanged on this error. All values are valid.
///
/// # Examples
/// ```
/// use ricemath_numconv::write_cardinal;
/// let mut out = [0; 64];
/// assert_eq!(write_cardinal(-121, &mut out)?, "minus one hundred twenty-one");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/words.md#write_cardinal`
/// - Status: complete
/// - Source: Long and short scales (locator: missing; not read), role see-also.
pub fn write_cardinal(value: i128, out: &mut [u8]) -> Result<&str, Error> {
    buffered(out, |emit| {
        if value < 0 {
            emit("minus ")?;
        }
        number(value.unsigned_abs(), false, emit)
    })
}

/// Writes a position in English words, for example `one thousand twenty-first`.
/// This is the English [ordinal](https://en.wikipedia.org/wiki/Ordinal_numeral) name of any `u128`.
/// Only the last word changes.
/// Uses short scale names through undecillion, hyphens, and no `and`.
/// Returns the written part of `out`. Bytes after that part do not change.
///
/// # How it fits
/// It uses the same words as [`write_cardinal`]. For digits with an ending, such as `21st`,
/// use [`write_ordinal_number`].
///
/// # Ranges
/// `value` is any `u128`, from 0 through `u128::MAX` (2^128 - 1).
/// The value is dimensionless.
///
/// # Errors
/// Returns [`Error::Length`] with name `out` and the required byte length if
/// `out` is too short. The buffer stays unchanged on this error. All values are valid.
///
/// # Examples
/// ```
/// use ricemath_numconv::write_ordinal;
/// let mut out = [0; 64];
/// assert_eq!(write_ordinal(1021, &mut out)?, "one thousand twenty-first");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/words.md#write_ordinal`
/// - Status: complete
/// - Source: Ordinal numeral (locator: missing; not read), role see-also.
pub fn write_ordinal(value: u128, out: &mut [u8]) -> Result<&str, Error> {
    buffered(out, |emit| number(value, true, emit))
}

/// Writes a position as digits with a short ending, such as `21st` or `112th`.
/// Use it for labels such as "3rd place". The ending is an
/// [ordinal indicator](https://en.wikipedia.org/wiki/Ordinal_indicator).
/// Values ending in 11, 12, or 13 use `th`. Otherwise the last digit selects
/// `st`, `nd`, `rd`, or `th`. All `u128` values are valid.
/// Returns the written part of `out`. Bytes after that part do not change.
///
/// # How it fits
/// For the same position in words use [`write_ordinal`]. For plain digits in base 10
/// use [`crate::write_radix`].
///
/// # Ranges
/// `value` is any `u128`, from 0 through `u128::MAX` (2^128 - 1).
/// The value is dimensionless.
///
/// # Errors
/// Returns [`Error::Length`] with name `out` and the required byte length if
/// `out` is too short. The buffer stays unchanged on this error.
///
/// # Examples
/// ```
/// use ricemath_numconv::write_ordinal_number;
/// let mut out = [0; 64];
/// assert_eq!(write_ordinal_number(21, &mut out)?, "21st");
/// assert_eq!(write_ordinal_number(112, &mut out)?, "112th");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/words.md#write_ordinal_number`
/// - Status: complete
/// - Source: Ordinal indicator (locator: missing; not read), role see-also.
pub fn write_ordinal_number(value: u128, out: &mut [u8]) -> Result<&str, Error> {
    buffered(out, |emit| {
        let mut place = 1_u128;
        while value / place >= 10 {
            place *= 10;
        }
        while place != 0 {
            let digit = usize::try_from(value / place % 10).unwrap_or(0);
            emit("0123456789".get(digit..digit + 1).unwrap_or(""))?;
            place /= 10;
        }
        let suffix = match (value % 100, value % 10) {
            (11..=13, _) => "th",
            (_, 1) => "st",
            (_, 2) => "nd",
            (_, 3) => "rd",
            _ => "th",
        };
        emit(suffix)
    })
}
