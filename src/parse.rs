//! Strict English cardinal names in the short scale.

use core::{iter::Peekable, str::Split};

use crate::Error;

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
const OVERFLOW: Error = Error::Overflow {
    function: "parse_cardinal",
};

type Words<'a> = Peekable<Split<'a, char>>;

/// Names the input argument and the failed grammar rule.
fn invalid(reason: &'static str) -> Error {
    Error::InvalidInput {
        name: "text",
        reason,
    }
}

/// Reads a positive word below twenty.
fn small(text: &str) -> Option<i128> {
    match text {
        "one" => Some(1),
        "two" => Some(2),
        "three" => Some(3),
        "four" => Some(4),
        "five" => Some(5),
        "six" => Some(6),
        "seven" => Some(7),
        "eight" => Some(8),
        "nine" => Some(9),
        "ten" => Some(10),
        "eleven" => Some(11),
        "twelve" => Some(12),
        "thirteen" => Some(13),
        "fourteen" => Some(14),
        "fifteen" => Some(15),
        "sixteen" => Some(16),
        "seventeen" => Some(17),
        "eighteen" => Some(18),
        "nineteen" => Some(19),
        _ => None,
    }
}

/// Reads a tens word, with an optional hyphen and a unit from one to nine.
fn below_hundred(text: &str) -> Option<i128> {
    if let Some(value) = small(text) {
        return Some(value);
    }
    let (tens, unit) = text
        .split_once('-')
        .map_or((text, None), |(tens, unit)| (tens, Some(unit)));
    let value = match tens {
        "twenty" => 20,
        "thirty" => 30,
        "forty" => 40,
        "fifty" => 50,
        "sixty" => 60,
        "seventy" => 70,
        "eighty" => 80,
        "ninety" => 90,
        _ => return None,
    };
    match unit {
        None => Some(value),
        Some(word) => small(word)
            .filter(|&number| number < 10)
            .and_then(|number| value.checked_add(number)),
    }
}

/// Reads a nonzero group from one to nine hundred ninety-nine.
fn group(words: &mut Words<'_>) -> Result<i128, Error> {
    let first = words.next().and_then(below_hundred).ok_or_else(|| {
        invalid(
            "each group must start with a lowercase number from one to ninety-nine; use hyphens",
        )
    })?;
    if words.peek() != Some(&"hundred") {
        return Ok(first);
    }
    if first > 9 {
        return Err(invalid("hundred must follow one to nine"));
    }
    words.next();
    let hundreds = first.checked_mul(100).ok_or(OVERFLOW)?;
    if let Some(rest) = words.peek().and_then(|word| below_hundred(word)) {
        words.next();
        return hundreds.checked_add(rest).ok_or(OVERFLOW);
    }
    Ok(hundreds)
}

/// Reads a scale word as a power of one thousand.
fn scale(text: &str) -> Option<i128> {
    let mut value = 1000_i128;
    for name in SCALES {
        if text == name {
            return Some(value);
        }
        value = value.checked_mul(1000)?;
    }
    None
}

/// Reads English number words and gives the number, for example `minus one hundred twenty-one`
/// gives -121. It reads exactly the English form from [`crate::write_cardinal`].
/// Uses lowercase short scale names through undecillion, single spaces,
/// hyphens in compound tens, and an optional `minus ` prefix. Does not accept
/// `and`, extra zero groups, or `minus zero`.
///
/// # How it fits
/// It is the inverse of [`crate::write_cardinal`]. For digits instead of words use
/// [`crate::parse_radix`]. There is no parser for ordinals.
///
/// # Ranges
/// The result is any `i128`, from `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1).
/// Only the English form from `write_cardinal` is valid. The value is dimensionless.
///
/// # Errors
/// Returns [`Error::InvalidInput`] with name `text` and the failed rule for
/// nonstandard text. Returns [`Error::Overflow`] with function `parse_cardinal`
/// if the value does not fit in `i128`. Each arithmetic step is checked.
///
/// # Examples
/// ```
/// use ricemath_numconv::parse_cardinal;
/// assert_eq!(parse_cardinal("minus one hundred twenty-one"), Ok(-121));
/// assert_eq!(parse_cardinal("one million one"), Ok(1_000_001));
/// assert!(parse_cardinal("one hundred and one").is_err());
/// ```
///
/// # References
///
/// - Method: `docs/methods/parse.md#parse_cardinal`
/// - Status: complete
/// - Source: Long and short scales (locator: missing; not read), role see-also.
pub fn parse_cardinal(text: &str) -> Result<i128, Error> {
    if text == "zero" {
        return Ok(0);
    }
    let (negative, text) = text
        .strip_prefix("minus ")
        .map_or((false, text), |rest| (true, rest));
    let mut words = text.split(' ').peekable();
    let mut previous = i128::MAX;
    let mut total = 0_i128;
    loop {
        let value = group(&mut words)?;
        let Some(word) = words.next() else {
            total = total.checked_sub(value).ok_or(OVERFLOW)?;
            break;
        };
        let place = scale(word).ok_or_else(|| {
            invalid("a group must end or precede a short scale name; use single spaces and no and")
        })?;
        if place >= previous {
            return Err(invalid("scale names must be unique and decrease"));
        }
        previous = place;
        let term = value.checked_mul(place).ok_or(OVERFLOW)?;
        total = total.checked_sub(term).ok_or(OVERFLOW)?;
        if words.peek().is_none() {
            break;
        }
    }
    if negative {
        Ok(total)
    } else {
        total.checked_neg().ok_or(OVERFLOW)
    }
}
