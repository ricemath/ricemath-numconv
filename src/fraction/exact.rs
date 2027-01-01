//! The code of the `fraction` module (the facade is `src/fraction.rs`).

use crate::Error;

const DEN_ZERO: Error = Error::InvalidInput {
    name: "den",
    reason: "must not be zero",
};
const MAX_DEN: Error = Error::InvalidInput {
    name: "max_denominator",
    reason: "must be at least 1",
};
const DENOMINATOR: Error = Error::InvalidInput {
    name: "denominator",
    reason: "must be at least 1",
};
const TEXT: Error = Error::InvalidInput {
    name: "text",
    reason: "must be a decimal number, a fraction or a mixed number",
};
const NOT_FINITE: Error = Error::InvalidInput {
    name: "x",
    reason: "must be finite",
};

/// How `fraction_to_decimal_text` rounds the last digit.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[non_exhaustive]
pub enum Rounding {
    /// Round to the nearest digit; a tie goes to the even digit.
    HalfEven,
    /// Round to the nearest digit; a tie goes away from zero.
    HalfUp,
    /// Drop the digits that do not fit.
    TowardZero,
}

fn overflow(function: &'static str) -> Error {
    Error::Overflow { function }
}

fn gcd(mut a: u128, mut b: u128) -> u128 {
    while b != 0 {
        (a, b) = (b, a % b);
    }
    a
}

/// A signed numerator from a magnitude.
fn signed(negative: bool, magnitude: u128, function: &'static str) -> Result<i128, Error> {
    if negative && magnitude == i128::MIN.unsigned_abs() {
        return Ok(i128::MIN);
    }
    let value = i128::try_from(magnitude).map_err(|_| overflow(function))?;
    Ok(if negative { -value } else { value })
}

fn reduce(negative: bool, n: u128, d: u128, function: &'static str) -> Result<(i128, u128), Error> {
    if d == 0 {
        return Err(DEN_ZERO);
    }
    let g = gcd(n, d);
    Ok((signed(negative, n / g, function)?, d / g))
}

/// The pieces of a finite double: sign, mantissa and binary exponent (value = m * 2^e).
fn decompose(x: f64) -> Result<(bool, u64, i32), Error> {
    let bits = x.to_bits();
    let negative = bits >> 63 == 1;
    let exponent = i32::try_from((bits >> 52) & 0x7FF).map_err(|_| NOT_FINITE)?;
    let fraction = bits & ((1_u64 << 52) - 1);
    match exponent {
        0x7FF => Err(NOT_FINITE),
        0 => Ok((negative, fraction, -1074)),
        _ => Ok((negative, fraction | (1_u64 << 52), exponent - 1075)),
    }
}

/// Writes the text in a scratch array first, so that a short `out` stays unchanged.
struct Text {
    buf: [u8; 256],
    len: usize,
}

impl Text {
    const fn new() -> Self {
        Self {
            buf: [0; 256],
            len: 0,
        }
    }

    fn put(&mut self, bytes: &[u8]) {
        for &byte in bytes {
            if let Some(slot) = self.buf.get_mut(self.len) {
                *slot = byte;
                self.len += 1;
            }
        }
    }

    fn number(&mut self, mut value: u128) {
        let mut digits = [0_u8; 40];
        let mut start = digits.len();
        loop {
            start -= 1;
            let digit = u8::try_from(value % 10).unwrap_or(0);
            if let Some(slot) = digits.get_mut(start) {
                *slot = b'0' + digit;
            }
            value /= 10;
            if value == 0 {
                break;
            }
        }
        self.put(digits.get(start..).unwrap_or(&[]));
    }

    fn emit(self, out: &mut [u8]) -> Result<&str, Error> {
        let found = out.len();
        let target = out.get_mut(..self.len).ok_or(Error::Length {
            name: "out",
            expected: self.len,
            found,
        })?;
        target.copy_from_slice(self.buf.get(..self.len).unwrap_or(&[]));
        core::str::from_utf8(target).map_err(|_| Error::Write)
    }
}

fn pow10(exponent: i64, function: &'static str) -> Result<u128, Error> {
    let exponent = u32::try_from(exponent).map_err(|_| overflow(function))?;
    10_u128.checked_pow(exponent).ok_or(overflow(function))
}

fn digits_only(text: &str) -> bool {
    text.bytes().all(|b| b.is_ascii_digit())
}

fn exponent_of(text: &str) -> Result<i64, Error> {
    let (negative, digits) = match text.as_bytes().first() {
        Some(b'-') => (true, text.get(1..).unwrap_or("")),
        Some(b'+') => (false, text.get(1..).unwrap_or("")),
        _ => (false, text),
    };
    if digits.is_empty() || !digits_only(digits) {
        return Err(TEXT);
    }
    let mut value: i64 = 0;
    for byte in digits.bytes() {
        value = (value * 10 + i64::from(byte - b'0')).min(1_000_000);
    }
    Ok(if negative { -value } else { value })
}

/// Reads the exact value of a decimal text.
///
/// The text is an optional sign, digits with an optional point, and an optional exponent
/// (`e` or `E`, an optional sign and digits). No rounding and no binary float is used.
///
/// The value is dimensionless.
///
/// # Ranges
/// The reduced numerator is `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1).
/// The reduced denominator is 1 through `u128::MAX` (2^128 - 1).
/// The significand and powers of ten must also fit in `u128` before reduction;
/// otherwise the function gives `Overflow`. Only decimal digits, an optional sign,
/// an optional point and an optional exponent are valid. Spaces are not valid.
///
/// # Errors
/// `InvalidInput` for text that is not a decimal number, `Overflow` when the reduced numerator
/// or denominator does not fit.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::decimal_text_to_fraction;
/// assert_eq!(decimal_text_to_fraction("0.125")?, (1, 8));
/// assert_eq!(decimal_text_to_fraction("2.5E2")?, (250, 1));
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#decimal_text_to_fraction`
/// - Status: complete
pub fn decimal_text_to_fraction(text: &str) -> Result<(i128, u128), Error> {
    const NAME: &str = "decimal_text_to_fraction";
    let (negative, body) = match text.as_bytes().first() {
        Some(b'-') => (true, text.get(1..).unwrap_or("")),
        Some(b'+') => (false, text.get(1..).unwrap_or("")),
        _ => (false, text),
    };
    let (mantissa, exponent) = match body.split_once(['e', 'E']) {
        Some((m, e)) => (m, exponent_of(e)?),
        None => (body, 0),
    };
    let (whole, fraction) = mantissa.split_once('.').unwrap_or((mantissa, ""));
    if whole.len() + fraction.len() == 0 || !digits_only(whole) || !digits_only(fraction) {
        return Err(TEXT);
    }
    let fraction = fraction.trim_end_matches('0');
    let mut value: u128 = 0;
    for byte in whole.bytes().chain(fraction.bytes()) {
        value = value
            .checked_mul(10)
            .and_then(|v| v.checked_add(u128::from(byte - b'0')))
            .ok_or(overflow(NAME))?;
    }
    if value == 0 {
        return Ok((0, 1));
    }
    let mut scale = exponent - i64::try_from(fraction.len()).map_err(|_| overflow(NAME))?;
    while value % 10 == 0 {
        value /= 10;
        scale += 1;
    }
    if scale >= 0 {
        let n = value
            .checked_mul(pow10(scale, NAME)?)
            .ok_or(overflow(NAME))?;
        reduce(negative, n, 1, NAME)
    } else {
        reduce(negative, value, pow10(-scale, NAME)?, NAME)
    }
}

/// Gives the exact value of a double as a fraction.
///
/// Each finite double is an integer times a power of two, so the denominator is a power of
/// two: `0.1` is `3602879701896397/36028797018963968` (the denominator is 2^55).
///
/// The value is dimensionless.
/// The fraction is computed exactly in integers, with no rounding in `f32`.
///
/// # Ranges
/// `x` is any finite `f64` whose exact fraction fits these bounds:
/// the numerator is `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1);
/// the denominator is 1 through `u128::MAX` (2^128 - 1).
/// An exact fraction outside these bounds gives `Overflow`.
///
/// # Errors
/// `InvalidInput` for NaN and infinity, `Overflow` when the value does not fit.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::float_to_fraction_exact;
/// assert_eq!(float_to_fraction_exact(0.5)?, (1, 2));
/// assert_eq!(float_to_fraction_exact(0.1)?, (3_602_879_701_896_397, 1_u128 << 55));
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#float_to_fraction_exact`
/// - Status: complete
pub fn float_to_fraction_exact(x: f64) -> Result<(i128, u128), Error> {
    const NAME: &str = "float_to_fraction_exact";
    let (negative, mut m, mut e) = decompose(x)?;
    if m == 0 {
        return Ok((0, 1));
    }
    let zeros = m.trailing_zeros();
    m >>= zeros;
    e += i32::try_from(zeros).map_err(|_| overflow(NAME))?;
    let m = u128::from(m);
    if let Ok(up) = u32::try_from(e) {
        if m.leading_zeros() <= up {
            return Err(overflow(NAME));
        }
        Ok((signed(negative, m << up, NAME)?, 1))
    } else {
        let down = e.unsigned_abs();
        if down > 127 {
            return Err(overflow(NAME));
        }
        Ok((signed(negative, m, NAME)?, 1_u128 << down))
    }
}

/// The product of two `u128` values as (high, low) halves.
fn mul_wide(a: u128, b: u128) -> (u128, u128) {
    let mask = u128::from(u64::MAX);
    let (a1, a0) = (a >> 64, a & mask);
    let (b1, b0) = (b >> 64, b & mask);
    let mid = a0 * b1 + ((a0 * b0) >> 64);
    let mid2 = a1 * b0 + (mid & mask);
    let high = a1 * b1 + (mid >> 64) + (mid2 >> 64);
    let low = a.wrapping_mul(b);
    (high, low)
}

/// The best fraction for the exact value `n/d` (both positive, `d > max`), as a magnitude.
fn best_magnitude(n: u128, d: u128, max: u64) -> Result<(u128, u128), Error> {
    const NAME: &str = "best_fraction_exact";
    let max = u128::from(max);
    let (mut p0, mut q0, mut p1, mut q1) = (0_u128, 1_u128, 1_u128, 0_u128);
    let (mut n, mut d) = (n, d);
    loop {
        let a = n / d;
        let q2 = a.checked_mul(q1).and_then(|v| v.checked_add(q0));
        let Some(q2) = q2.filter(|&q| q <= max) else {
            break;
        };
        let p2 = a
            .checked_mul(p1)
            .and_then(|v| v.checked_add(p0))
            .ok_or(overflow(NAME))?;
        (p0, q0, p1, q1) = (p1, q1, p2, q2);
        (n, d) = (d, n - a * d);
    }
    let k = (max - q0) / q1;
    // The tail is n/d. The convergent is nearer when d (q0 + 2 k q1) < q1 n.
    let left = mul_wide(d, q0 + 2 * k * q1);
    let right = mul_wide(q1, n);
    let candidate = || -> Result<(u128, u128), Error> {
        let p = k
            .checked_mul(p1)
            .and_then(|v| v.checked_add(p0))
            .ok_or(overflow(NAME))?;
        Ok((p, q0 + k * q1))
    };
    match left.cmp(&right) {
        core::cmp::Ordering::Less => Ok((p1, q1)),
        core::cmp::Ordering::Greater => candidate(),
        core::cmp::Ordering::Equal => {
            let other = candidate()?;
            Ok(if q1 <= other.1 { (p1, q1) } else { other })
        }
    }
}

/// Finds the fraction `p/q` with `q <= max_denominator` that is nearest to `num/den`.
///
/// The method expands the exact value into continued-fraction convergents and compares the last
/// convergent with the last semiconvergent, exactly in integers. On a tie the smaller
/// denominator wins. The result is in lowest terms.
///
/// The value is dimensionless.
///
/// # Ranges
/// `num` is any `i128`, from `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1).
/// `den` is 1 through `u128::MAX` (2^128 - 1); `den == 0` is invalid.
/// `max_denominator` is 1 through `u64::MAX` (2^64 - 1).
/// The result has the same integer bounds and is in lowest terms.
///
/// # Errors
/// `InvalidInput` for `den == 0` or `max_denominator < 1`; `Overflow` when a result does not fit
/// in `i128` (numerator) or `u128` (denominator).
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::best_fraction_exact;
/// assert_eq!(best_fraction_exact(333, 1000, 10)?, (1, 3));
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#best_fraction_exact`
/// - Status: complete
pub fn best_fraction_exact(
    num: i128,
    den: u128,
    max_denominator: u64,
) -> Result<(i128, u128), Error> {
    const NAME: &str = "best_fraction_exact";
    if max_denominator < 1 {
        return Err(MAX_DEN);
    }
    let negative = num < 0;
    let (n, d) = reduce(false, num.unsigned_abs(), den, NAME)?;
    let (n, d) = (n.unsigned_abs(), d);
    if d <= u128::from(max_denominator) {
        return reduce(negative, n, d, NAME);
    }
    let (p, q) = best_magnitude(n, d, max_denominator)?;
    reduce(negative, p, q, NAME)
}

/// Finds the fraction `p/q` with `q <= max_denominator` that is nearest to the exact value of
/// the double `x`.
///
/// The value is dimensionless.
/// The fraction is computed exactly in integers, with no rounding in `f32`.
///
/// # Ranges
/// `x` is any finite `f64`. `max_denominator` is 1 through `u64::MAX` (2^64 - 1).
/// The exact input fraction and result must have a numerator from
/// `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1) and a denominator from 1 through `u128::MAX` (2^128 - 1).
/// An exact input fraction outside these bounds gives `Overflow`, even when an
/// approximation could fit.
///
/// # Errors
/// `InvalidInput` for NaN, infinity or `max_denominator < 1`; `Overflow` when the exact value
/// of `x` (for example `1e-300`) does not fit in a fraction.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::best_fraction;
/// assert_eq!(best_fraction(core::f64::consts::PI, 1000)?, (355, 113));
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#best_fraction`
/// - Status: complete
pub fn best_fraction(x: f64, max_denominator: u64) -> Result<(i128, u128), Error> {
    let (num, den) = float_to_fraction_exact(x)?;
    best_fraction_exact(num, den, max_denominator)
}

/// Like `best_fraction`, for a decimal text: `"0.333"` is read as 333/1000, not as a double.
///
/// The value is dimensionless.
///
/// # Ranges
/// `text` is decimal digits with an optional sign, point and exponent.
/// Its reduced numerator is `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1);
/// its denominator is 1 through `u128::MAX` (2^128 - 1). Intermediate decimal integers
/// must fit in `u128`, as in `decimal_text_to_fraction`.
/// `max_denominator` is 1 through `u64::MAX` (2^64 - 1).
///
/// # Errors
/// `InvalidInput` for text that is not a decimal number or for `max_denominator < 1`.
/// `Overflow` when the reduced exact value of the text does not fit in `i128` over `u128`,
/// or when a result does not fit. These are the bounds of `decimal_text_to_fraction`
/// and `best_fraction_exact`.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::best_fraction_text;
/// assert_eq!(best_fraction_text("0.3333", 10)?, (1, 3));
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#best_fraction_text`
/// - Status: complete
pub fn best_fraction_text(text: &str, max_denominator: u64) -> Result<(i128, u128), Error> {
    let (num, den) = decimal_text_to_fraction(text)?;
    best_fraction_exact(num, den, max_denominator)
}

/// The nearest multiple of 1/`denominator` to `x`, as a count of those units and a sign.
fn nearest_scaled(x: f64, denominator: u64) -> Result<(bool, u128), Error> {
    const NAME: &str = "nearest_fraction_of";
    if denominator < 1 {
        return Err(DENOMINATOR);
    }
    let (negative, m, e) = decompose(x)?;
    let product = u128::from(m) * u128::from(denominator);
    let units = if let Ok(up) = u32::try_from(e) {
        if product.leading_zeros() <= up {
            return Err(overflow(NAME));
        }
        product << up
    } else {
        let down = e.unsigned_abs();
        if down >= 128 {
            0
        } else {
            let quotient = product >> down;
            let rest = product & ((1_u128 << down) - 1);
            let half = 1_u128 << (down - 1);
            quotient + u128::from(rest > half || (rest == half && quotient % 2 == 1))
        }
    };
    Ok((negative, units))
}

/// Rounds `x` to the nearest multiple of 1/`denominator` and gives a mixed number
/// `(whole, num, den)` in lowest terms.
///
/// A tie goes to the even numerator before the reduction. `whole` is the integer part toward
/// zero; `num` has the sign of the value, so `-2.3` with 16 gives `(-2, -5, 16)`. The value is
/// `whole + num/den`. The denominator is a `u64` so that all products stay exact.
///
/// The value is dimensionless.
/// The fraction is computed exactly in integers, with no rounding in `f32`.
///
/// # Ranges
/// `x` is any finite `f64`. `denominator` is 1 through `u64::MAX` (2^64 - 1).
/// The rounded whole part and signed numerator must fit from
/// `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1). The reduced denominator is
/// 1 through `u128::MAX` (2^128 - 1). The scaled magnitude must fit in `u128`.
/// A value or intermediate outside these bounds gives `Overflow`.
///
/// # Errors
/// `InvalidInput` for NaN, infinity or `denominator < 1`; `Overflow` when the result does not fit.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::nearest_fraction_of;
/// assert_eq!(nearest_fraction_of(2.3, 16)?, (2, 5, 16));
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#nearest_fraction_of`
/// - Status: complete
pub fn nearest_fraction_of(x: f64, denominator: u64) -> Result<(i128, i128, u128), Error> {
    const NAME: &str = "nearest_fraction_of";
    let (negative, units) = nearest_scaled(x, denominator)?;
    let d = u128::from(denominator);
    let (rest, den) = reduce(false, units % d, d, NAME)?;
    Ok((
        signed(negative, units / d, NAME)?,
        if negative { -rest } else { rest },
        den,
    ))
}

/// The error `x - result` of `nearest_fraction_of`, as a double.
///
/// The difference is computed exactly in integers and rounded once to the nearest `f64`, so the
/// error is correct also when it is far smaller than one unit in the last place of `x`.
///
/// The value is dimensionless.
/// The fraction rounding is computed exactly in integers, with no rounding in `f32`.
/// The final error is computed in `f64`.
///
/// # Ranges
/// `x` is any finite `f64`. `denominator` is 1 through `u64::MAX` (2^64 - 1).
/// The scaled magnitude must fit in `u128`. The result is a signed `f64` residual.
///
/// # Errors
/// `InvalidInput` for NaN, infinity or `denominator < 1`.
/// `Overflow` when the scaled magnitude does not fit in `u128`.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::nearest_fraction_error;
/// assert!((nearest_fraction_error(2.3, 16)? + 0.0125).abs() < 1e-12);
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#nearest_fraction_error`
/// - Status: complete
pub fn nearest_fraction_error(x: f64, denominator: u64) -> Result<f64, Error> {
    const NAME: &str = "nearest_fraction_of";
    // The same checks and overflow errors as `nearest_fraction_of`.
    nearest_scaled(x, denominator)?;
    let (negative, m, e) = decompose(x)?;
    if m == 0 || e >= 0 {
        // x is 0, or x is a whole number of units: the error is exactly 0.
        return Ok(0.0);
    }
    let k = e.unsigned_abs();
    if k >= 128 {
        // Every unit is larger than x, so the nearest multiple is 0 and the error is x.
        return Ok(x);
    }
    let d = u128::from(denominator);
    // x = product / 2^k / d, exactly. product < 2^117, so it fits in u128.
    let product = u128::from(m) * d;
    let quotient = product >> k;
    let rest = product & ((1_u128 << k) - 1);
    let half = 1_u128 << (k - 1);
    let up = rest > half || (rest == half && quotient % 2 == 1);
    // x - n/d, in units of 1/(2^k * d): rest when rounded down, rest - 2^k when rounded up.
    let distance = if up { (1_u128 << k) - rest } else { rest };
    if distance == 0 {
        return Ok(0.0);
    }
    // x - fraction is negative when x is positive and rounded up, or x is negative and rounded down.
    let magnitude = quotient_to_f64(distance, d, -i32::try_from(k).map_err(|_| overflow(NAME))?);
    Ok(if negative == up {
        magnitude
    } else {
        -magnitude
    })
}

/// The rounding residual with a first-order standard deviation for measured `x`.
///
/// The denominator is an exact setting. Slopes from both sides and two step widths
/// must agree. The value is bit for bit the result of [`nearest_fraction_error`].
/// The value and standard deviation are dimensionless.
///
/// # Errors
/// Returns the plain function's errors. Returns `InvalidInput` for `x` when
/// no single finite slope can be found, including a rounding tie or steps that
/// cannot resolve the rounding grid.
/// An exact input needs no slope, even at a tie.
///
/// # Examples
/// ```
/// use num_core::measured::Measured;
/// use ricemath_numconv::nearest_fraction_error_u;
/// let result = nearest_fraction_error_u(Measured::new(0.125, 0.001)?, 16)?;
/// assert_eq!(result.value.to_bits(), 0.0_f64.to_bits());
/// assert!((result.std_dev - 0.001).abs() < 1e-9);
/// # Ok::<(), Box<dyn core::error::Error>>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#nearest_fraction_error_u`
/// - Status: complete
pub fn nearest_fraction_error_u(
    x: num_core::measured::Measured<f64>,
    denominator: u64,
) -> Result<num_core::measured::Uncertain<f64>, Error> {
    let value = nearest_fraction_error(x.value(), denominator)?;
    let ([std_dev], warning) = crate::numeric_slope::std_devs(
        |values: &[f64; 1]| {
            let [value] = *values;
            nearest_fraction_error(value, denominator).ok().map(|v| [v])
        },
        &["x"],
        &[x.value()],
        &[x.std_dev()],
    )
    .map_err(|_| Error::InvalidInput {
        name: "x",
        reason: "no single finite slope at this input",
    })?;
    // Between ties the residual is x minus a constant, so its derivative is 1.
    // Large trial steps can sample the same residual on several rounding cells.
    // Refuse such an aliased slope instead of reporting zero uncertainty.
    if x.std_dev() > 0.0 && (std_dev / x.std_dev() - 1.0).abs() > 1.0 / 1_000_000.0 {
        return Err(Error::InvalidInput {
            name: "x",
            reason: "no single finite slope at this input",
        });
    }
    Ok(num_core::measured::Uncertain {
        value,
        std_dev,
        warning,
    })
}

/// The double nearest to `num / den * 2^scale`, with one rounding. Needs `num > 0` and `den >= 1`.
///
/// Long division makes 64 significant bits and a sticky bit for the rest. The rounding is then
/// to 53 bits, or to the subnormal grid of 2^-1074 when the value is below 2^-1022. A tie goes to
/// the even significand. The result is never large here, since the caller's error is at most 0.5.
fn quotient_to_f64(num: u128, den: u128, scale: i32) -> f64 {
    let q = num / den;
    let mut r = num % den;
    let mut m: u128;
    let mut e = scale;
    let mut sticky = false;
    if q >= (1_u128 << 64) {
        // Too many integer bits: drop the low ones into the sticky bit.
        let extra = 128 - q.leading_zeros() - 64;
        sticky = q & ((1_u128 << extra) - 1) != 0;
        m = q >> extra;
        e += i32::try_from(extra).unwrap_or(0);
    } else {
        // Make the bits after the point until the top bit of m is at 2^63.
        m = q;
        while m < (1_u128 << 63) {
            r <<= 1;
            let bit = u128::from(r >= den);
            if bit == 1 {
                r -= den;
            }
            m = (m << 1) | bit;
            e -= 1;
        }
    }
    sticky = sticky || r != 0;
    // The top bit of m is 2^(63 + e). Keep 53 bits, or fewer in the subnormal range.
    let top = 63 + e;
    let keep = if top >= -1022 { 53 } else { top + 1075 };
    let drop = 64 - keep;
    if drop > 64 {
        return 0.0;
    }
    let drop_u = u32::try_from(drop).unwrap_or(0);
    let kept = m >> drop_u;
    let low = m & ((1_u128 << drop_u) - 1);
    let half = 1_u128 << (drop_u - 1);
    let up = low > half || (low == half && (sticky || kept % 2 == 1));
    let significand = kept + u128::from(up);
    // significand <= 2^53, so the two halves and their sum are exact doubles.
    let high = f64::from(u32::try_from(significand >> 32).unwrap_or(0));
    let low = f64::from(u32::try_from(significand & 0xFFFF_FFFF).unwrap_or(0));
    scale_pow2(high * 4_294_967_296.0 + low, e + drop)
}

/// The power of two `2^e` for `-1022 <= e <= 1023`.
fn pow2(e: i32) -> f64 {
    let biased = u64::try_from(e + 1023).unwrap_or(0);
    f64::from_bits(biased << 52)
}

/// `v * 2^s` for an integer `v` from 0 to 2^53, when the exact result is a double.
fn scale_pow2(v: f64, s: i32) -> f64 {
    if s < -1022 {
        (v * pow2(-1022)) * pow2(s + 1022)
    } else {
        v * pow2(s.min(1023))
    }
}

fn put_fraction(text: &mut Text, n: u128, d: u128) {
    text.number(n);
    text.put(b"/");
    text.number(d);
}

/// Writes an improper fraction as a mixed number: `"2 5/16"`, `"-2 5/16"`, `"5/16"`, `"3"`, `"0"`.
///
/// The fraction is reduced first.
///
/// The value is dimensionless.
///
/// # Ranges
/// `num` is any `i128`, from `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1).
/// `den` is 1 through `u128::MAX` (2^128 - 1). The reduced numerator magnitude must
/// fit in `i128::MAX`; otherwise the function gives `Overflow`.
/// A short `out` gives `Length`.
///
/// # Errors
/// `InvalidInput` for `den == 0`, `Length` for a short `out` (then `out` stays unchanged).
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::write_mixed;
/// let mut out = [0; 64];
/// assert_eq!(write_mixed(-37, 16, &mut out)?, "-2 5/16");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#write_mixed`
/// - Status: complete
pub fn write_mixed(num: i128, den: u128, out: &mut [u8]) -> Result<&str, Error> {
    let (n, d) = reduce(false, num.unsigned_abs(), den, "write_mixed")?;
    let (n, d) = (n.unsigned_abs(), d);
    let mut text = Text::new();
    if num < 0 {
        text.put(b"-");
    }
    if n % d == 0 || n >= d {
        text.number(n / d);
    }
    if n % d != 0 {
        if n >= d {
            text.put(b" ");
        }
        put_fraction(&mut text, n % d, d);
    }
    text.emit(out)
}

/// Writes a fraction in lowest terms as `"37/16"`; a whole number is `"3/1"`.
///
/// The value is dimensionless.
///
/// # Ranges
/// `num` is any `i128`, from `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1).
/// `den` is 1 through `u128::MAX` (2^128 - 1). The reduced numerator magnitude must
/// fit in `i128::MAX`; otherwise the function gives `Overflow`.
/// A short `out` gives `Length`.
///
/// # Errors
/// `InvalidInput` for `den == 0`, `Length` for a short `out` (then `out` stays unchanged).
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::write_fraction;
/// let mut out = [0; 64];
/// assert_eq!(write_fraction(74, 32, &mut out)?, "37/16");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#write_fraction`
/// - Status: complete
pub fn write_fraction(num: i128, den: u128, out: &mut [u8]) -> Result<&str, Error> {
    let (n, d) = reduce(false, num.unsigned_abs(), den, "write_fraction")?;
    let mut text = Text::new();
    if num < 0 {
        text.put(b"-");
    }
    put_fraction(&mut text, n.unsigned_abs(), d);
    text.emit(out)
}

/// The value of a single Unicode fraction character.
fn vulgar(c: char) -> Option<(u128, u128)> {
    Some(match c {
        '\u{BC}' => (1, 4),
        '\u{BD}' => (1, 2),
        '\u{BE}' => (3, 4),
        '\u{2150}' => (1, 7),
        '\u{2151}' => (1, 9),
        '\u{2152}' => (1, 10),
        '\u{2153}' => (1, 3),
        '\u{2154}' => (2, 3),
        '\u{2155}' => (1, 5),
        '\u{2156}' => (2, 5),
        '\u{2157}' => (3, 5),
        '\u{2158}' => (4, 5),
        '\u{2159}' => (1, 6),
        '\u{215A}' => (5, 6),
        '\u{215B}' => (1, 8),
        '\u{215C}' => (3, 8),
        '\u{215D}' => (5, 8),
        '\u{215E}' => (7, 8),
        _ => return None,
    })
}

fn number_of(text: &str) -> Result<u128, Error> {
    if text.is_empty() || !digits_only(text) {
        return Err(TEXT);
    }
    text.bytes().try_fold(0_u128, |acc, byte| {
        acc.checked_mul(10)
            .and_then(|v| v.checked_add(u128::from(byte - b'0')))
            .ok_or(overflow("parse_fraction"))
    })
}

/// The fraction part of a text: `n/d` or one Unicode fraction character.
fn fraction_part(text: &str) -> Result<(u128, u128), Error> {
    let mut chars = text.chars();
    if let (Some(c), None) = (chars.next(), chars.next()) {
        if let Some(found) = vulgar(c) {
            return Ok(found);
        }
    }
    let (n, d) = text.split_once('/').ok_or(TEXT)?;
    let d = number_of(d)?;
    if d == 0 {
        return Err(DEN_ZERO);
    }
    Ok((number_of(n)?, d))
}

/// Reads `"37/16"`, `"2 5/16"`, `"-1 1/2"`, `"3"` or a single Unicode fraction character, alone
/// or after a whole number (`"2½"` is 5/2).
///
/// The sign is the first character and applies to the whole value. The result is in lowest terms.
///
/// The value is dimensionless.
///
/// # Ranges
/// The reduced numerator is `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1).
/// The reduced denominator is 1 through `u128::MAX` (2^128 - 1). The decimal fields
/// and the combined mixed-number numerator must fit in `u128` before reduction.
/// Only the forms above are valid. A zero denominator is invalid.
///
/// # Errors
/// `InvalidInput` for a zero denominator and for other text; `Overflow` for a value that does not
/// fit.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::parse_fraction;
/// assert_eq!(parse_fraction("-1 1/2")?, (-3, 2));
/// assert_eq!(parse_fraction("2\u{BD}")?, (5, 2));
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#parse_fraction`
/// - Status: complete
pub fn parse_fraction(text: &str) -> Result<(i128, u128), Error> {
    const NAME: &str = "parse_fraction";
    let (negative, body) = match text.as_bytes().first() {
        Some(b'-') => (true, text.get(1..).unwrap_or("")),
        Some(b'+') => (false, text.get(1..).unwrap_or("")),
        _ => (false, text),
    };
    let split = body
        .find(|c: char| !c.is_ascii_digit())
        .unwrap_or(body.len());
    let (whole, rest) = body.split_at(split);
    let (whole, n, d) = if rest.is_empty() {
        (number_of(whole)?, 0, 1)
    } else if whole.is_empty() {
        let (n, d) = fraction_part(rest)?;
        (0, n, d)
    } else if rest.starts_with('/') {
        let (n, d) = fraction_part(body)?;
        (0, n, d)
    } else {
        let (n, d) = fraction_part(rest.strip_prefix(' ').unwrap_or(rest))?;
        (number_of(whole)?, n, d)
    };
    let top = whole
        .checked_mul(d)
        .and_then(|v| v.checked_add(n))
        .ok_or(overflow(NAME))?;
    reduce(negative, top, d, NAME)
}

/// Tells whether a reduced denominator gives a decimal that ends: it has only the prime factors
/// 2 and 5. Zero is not a denominator and gives `false`.
///
/// The value is dimensionless.
///
/// # Ranges
/// `den` is 0 through `u128::MAX` (2^128 - 1).
/// Zero gives `false`. Pass a reduced denominator for a fraction.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::is_terminating_decimal;
/// assert!(is_terminating_decimal(8));
/// assert!(!is_terminating_decimal(3));
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#is_terminating_decimal`
/// - Status: complete
#[must_use]
pub fn is_terminating_decimal(den: u128) -> bool {
    den != 0 && factors(den).is_some()
}

/// The exponents of 2 and 5 when no other prime divides `den`.
fn factors(mut den: u128) -> Option<(u32, u32)> {
    let twos = den.trailing_zeros();
    den >>= twos;
    let mut fives = 0;
    while den % 5 == 0 {
        den /= 5;
        fives += 1;
    }
    (den == 1).then_some((twos, fives))
}

/// Gives the number of decimal places that `1/den` and every `k/den` need: the larger of the
/// exponents of 2 and 5 in `den` (pass the reduced denominator).
///
/// The value is dimensionless.
///
/// # Ranges
/// `den` is 1 through `u128::MAX` (2^128 - 1) and has only the prime factors 2 and 5.
/// Pass a reduced denominator for a fraction.
///
/// # Errors
/// `InvalidInput` when `den` is zero or has another prime factor than 2 and 5.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::decimal_digits_needed;
/// assert_eq!(decimal_digits_needed(8)?, 3);
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#decimal_digits_needed`
/// - Status: complete
pub fn decimal_digits_needed(den: u128) -> Result<u32, Error> {
    if den == 0 {
        return Err(DEN_ZERO);
    }
    let (twos, fives) = factors(den).ok_or(Error::InvalidInput {
        name: "den",
        reason: "must have only the prime factors 2 and 5",
    })?;
    Ok(twos.max(fives))
}

/// Adds one unit in the last place; returns the carry out of the first digit.
fn round_up(digits: &mut [u8]) -> bool {
    for digit in digits.iter_mut().rev() {
        if *digit == 9 {
            *digit = 0;
        } else {
            *digit += 1;
            return false;
        }
    }
    true
}

/// Writes `num/den` with `digits` places after the point, using integers only.
///
/// Gives the text and `exact`, which is true when no digit was lost. A result that rounds to
/// zero has no sign. Rounding modes: see [`Rounding`]. The remainder step multiplies by 10, so
/// a remainder above `u128::MAX / 10` gives `Overflow`.
///
/// The value is dimensionless.
///
/// # Ranges
/// `num` is any `i128`, from `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1).
/// `den` is 1 through `u128::MAX` (2^128 - 1). `digits` is 0 through 100.
/// `rounding` is any `Rounding` variant. A short `out` gives `Length`.
/// The remainder products by 10 and by 2 must fit in `u128`, or the result is `Overflow`.
///
/// # Errors
/// `InvalidInput` for `den == 0` or `digits > 100`, `Overflow`, `Length` for a short `out`.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::{fraction_to_decimal_text, Rounding};
/// let mut out = [0; 64];
/// assert_eq!(fraction_to_decimal_text(2, 3, 2, Rounding::HalfEven, &mut out)?, ("0.67", false));
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#fraction_to_decimal_text`
/// - Status: complete
pub fn fraction_to_decimal_text(
    num: i128,
    den: u128,
    digits: u32,
    rounding: Rounding,
    out: &mut [u8],
) -> Result<(&str, bool), Error> {
    const NAME: &str = "fraction_to_decimal_text";
    if den == 0 {
        return Err(DEN_ZERO);
    }
    if digits > 100 {
        return Err(Error::InvalidInput {
            name: "digits",
            reason: "must be at most 100",
        });
    }
    let count = usize::try_from(digits).map_err(|_| overflow(NAME))?;
    let magnitude = num.unsigned_abs();
    let mut whole = magnitude / den;
    let mut rest = magnitude % den;
    let mut buf = [0_u8; 100];
    let places = buf.get_mut(..count).unwrap_or(&mut []);
    for slot in places.iter_mut() {
        rest = rest.checked_mul(10).ok_or(overflow(NAME))?;
        *slot = u8::try_from(rest / den).unwrap_or(0);
        rest %= den;
    }
    let exact = rest == 0;
    let twice = rest.checked_mul(2).ok_or(overflow(NAME))?;
    let last_odd = places.last().map_or(whole % 2, |d| u128::from(*d % 2)) == 1;
    let up = match rounding {
        Rounding::TowardZero => false,
        Rounding::HalfUp => twice >= den,
        Rounding::HalfEven => twice > den || (twice == den && last_odd),
    };
    if up && round_up(places) {
        whole = whole.checked_add(1).ok_or(overflow(NAME))?;
    }
    let mut text = Text::new();
    if num < 0 && (whole != 0 || places.iter().any(|d| *d != 0)) {
        text.put(b"-");
    }
    text.number(whole);
    if count > 0 {
        text.put(b".");
        for digit in places.iter() {
            text.put(&[b'0' + *digit]);
        }
    }
    Ok((text.emit(out)?, exact))
}

/// Writes a length in inches as feet and inches with the nearest fraction of an inch, as on a
/// tape measure: `63.44` with 16 is `5' 3 7/16"`.
///
/// The rounding is done on the total, so `11 16/16` inches carries into the next foot. A length
/// under one foot has no feet part; a negative length has a leading `-`.
///
/// The input is total inches. The output is in feet and inches.
/// The fraction is computed exactly in integers, with no rounding in `f32`.
/// The exact binary input is rounded to the nearest grid point. A tie goes to
/// the even numerator before reduction.
///
/// # Ranges
/// `total_inches` is any finite `f64`, in inches.
/// `denominator` is 1 through `u64::MAX` (2^64 - 1).
/// The scaled magnitude must fit in `u128`. The rounded whole inches must fit
/// from `i128::MIN` through `i128::MAX` (-2^127 through 2^127 - 1), as in `nearest_fraction_of`.
/// A short `out` gives `Length`.
///
/// # Errors
/// `InvalidInput` for NaN, infinity or `denominator < 1`.
/// `Overflow` when the scaled magnitude or rounded whole inches does not fit.
/// `Length` for a short `out`.
///
/// # Examples
/// ```
/// use ricemath_numconv::fraction::write_feet_inches;
/// let mut out = [0; 64];
/// assert_eq!(write_feet_inches(63.44, 16, &mut out)?, "5' 3 7/16\"");
/// # Ok::<(), ricemath_numconv::Error>(())
/// ```
///
/// # References
///
/// - Method: `docs/methods/exact.md#write_feet_inches`
/// - Status: complete
pub fn write_feet_inches(
    total_inches: f64,
    denominator: u64,
    out: &mut [u8],
) -> Result<&str, Error> {
    let (whole, num, den) = nearest_fraction_of(total_inches, denominator)?;
    let whole = whole.unsigned_abs();
    let mut text = Text::new();
    if total_inches < 0.0 && (whole != 0 || num != 0) {
        text.put(b"-");
    }
    if whole >= 12 {
        text.number(whole / 12);
        text.put(b"' ");
    }
    text.number(whole % 12);
    if num != 0 {
        text.put(b" ");
        put_fraction(&mut text, num.unsigned_abs(), den);
    }
    text.put(b"\"");
    text.emit(out)
}

#[rustfmt::skip]
#[path = "generated/exact.rs"]
mod forms;
pub use forms::*;
