//! Roman numerals from 1 to 3999 in the standard subtractive form.

use core::fmt::{self, Write};

use crate::Error;

const PARTS: [(u16, &str); 13] = [
    (1000, "M"),
    (900, "CM"),
    (500, "D"),
    (400, "CD"),
    (100, "C"),
    (90, "XC"),
    (50, "L"),
    (40, "XL"),
    (10, "X"),
    (9, "IX"),
    (5, "V"),
    (4, "IV"),
    (1, "I"),
];

/// Writes `value` as a Roman numeral in upper case, for example `MCMXCIV` for 1994.
/// Use it for dates, chapter numbers and similar labels.
/// The method is [greedy](https://en.wikipedia.org/wiki/Greedy_algorithm): it takes the largest part
/// of a fixed table as often as it fits.
///
/// # How it fits
/// [`parse_roman`] reads the text back. For English words use [`crate::write_cardinal`].
///
/// # Ranges
/// `value` is 1 through 3999. The value is dimensionless.
///
/// # Errors
/// [`Error::InvalidInput`] when `value` is 0 or above 3999, and [`Error::Write`] when `out`
/// reports an error.
///
/// # Examples
/// ```
/// use ricemath_numconv::roman::write_roman;
/// let mut out = String::new();
/// write_roman(1994, &mut out)?;
/// assert_eq!(out, "MCMXCIV");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/roman.md#write_roman`
/// - Status: complete
/// - Source: Greedy algorithm (locator: missing; not read), role see-also.
pub fn write_roman<W: Write>(value: u16, out: &mut W) -> Result<(), Error> {
    if !(1..=3999).contains(&value) {
        return Err(Error::InvalidInput {
            name: "value",
            reason: "must be from 1 to 3999",
        });
    }
    let mut rest = value;
    for (size, text) in PARTS {
        while rest >= size {
            out.write_str(text).map_err(|_| Error::Write)?;
            rest -= size;
        }
    }
    Ok(())
}

/// Removes each written part from the start of the text, and fails at the first difference.
struct Matcher<'a>(&'a str);

impl Write for Matcher<'_> {
    fn write_str(&mut self, part: &str) -> fmt::Result {
        self.0 = self.0.strip_prefix(part).ok_or(fmt::Error)?;
        Ok(())
    }
}

/// The value of a Roman numeral in upper case. Only the standard form is accepted: `IIII` and
/// `IC` are errors.
/// The function adds up the parts, writes the sum again with [`write_roman`], and compares the two texts.
///
/// # How it fits
/// It is the inverse of [`write_roman`]. For English words use [`crate::parse_cardinal`].
///
/// # Ranges
/// `text` is the standard upper case form of 1 through 3999.
/// The result is dimensionless.
///
/// # Errors
/// [`Error::InvalidInput`] when `text` is not the standard form of a number from 1 to 3999.
///
/// # Examples
/// ```
/// use ricemath_numconv::roman::parse_roman;
/// assert_eq!(parse_roman("MCMXCIV"), Ok(1994));
/// assert!(parse_roman("IIII").is_err());
/// ```
///
/// # References
///
/// - Method: `docs/methods/roman.md#parse_roman`
/// - Status: complete
pub fn parse_roman(text: &str) -> Result<u16, Error> {
    let invalid = Error::InvalidInput {
        name: "text",
        reason: "must be a standard Roman numeral from I to MMMCMXCIX",
    };
    let mut rest = text;
    let mut value = 0_u16;
    for (size, part) in PARTS {
        while let Some(next) = rest.strip_prefix(part) {
            rest = next;
            value = value.checked_add(size).ok_or(invalid)?;
        }
    }
    let mut matcher = Matcher(text);
    write_roman(value, &mut matcher).map_err(|_| invalid)?;
    if rest.is_empty() && matcher.0.is_empty() {
        Ok(value)
    } else {
        Err(invalid)
    }
}
