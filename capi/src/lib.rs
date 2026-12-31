//! C bindings with caller storage and no shared state.
//!
//! See `docs/c-api.md` for pointer rules and complete C examples.
use core::{fmt, ptr, slice, str};
use ricemath_numconv::Error;

/// Signed 128-bit two's complement value: high * 2^64 + low.
#[repr(C)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RmI128 {
    /// Signed upper half.
    pub high: i64,
    /// Unsigned lower half.
    pub low: u64,
}

impl RmI128 {
    fn value(self) -> i128 {
        (i128::from(self.high) << 64) | i128::from(self.low)
    }
}

impl From<i128> for RmI128 {
    fn from(value: i128) -> Self {
        let bytes = value.to_le_bytes();
        let mut low = [0; 8];
        let mut high = [0; 8];
        for (slot, byte) in low.iter_mut().chain(high.iter_mut()).zip(bytes) {
            *slot = byte;
        }
        Self {
            high: i64::from_le_bytes(high),
            low: u64::from_le_bytes(low),
        }
    }
}

/// Unsigned 128-bit value: high * 2^64 + low.
#[repr(C)]
#[derive(Debug, Clone, Copy)]
pub struct RmU128 {
    /// Upper half.
    pub high: u64,
    /// Lower half.
    pub low: u64,
}

impl RmU128 {
    fn value(self) -> u128 {
        (u128::from(self.high) << 64) | u128::from(self.low)
    }
}

/// Error detail. Strings are immutable UTF-8 with static lifetime, without NUL.
#[repr(C)]
#[derive(Debug, Clone, Copy)]
pub struct RmDetail {
    /// Status: 0 success, 1 invalid, 2 length, 3 overflow, 4 null, 5 internal.
    pub kind: i32,
    /// Argument name bytes.
    pub argument: *const u8,
    /// Argument name byte count.
    pub argument_len: usize,
    /// Reason bytes.
    pub reason: *const u8,
    /// Reason byte count.
    pub reason_len: usize,
    /// Required byte count for a length error; otherwise zero.
    pub expected: usize,
    /// Supplied byte count for a length error; otherwise zero.
    pub found: usize,
}

#[derive(Clone, Copy)]
struct Failure {
    kind: i32,
    argument: &'static str,
    reason: &'static str,
    expected: usize,
    found: usize,
}

impl Failure {
    fn new(kind: i32, argument: &'static str, reason: &'static str) -> Self {
        Self {
            kind,
            argument,
            reason,
            expected: 0,
            found: 0,
        }
    }
}

impl From<Error> for Failure {
    fn from(error: Error) -> Self {
        match error {
            Error::InvalidInput { name, reason } => Self::new(1, name, reason),
            Error::Length {
                name,
                expected,
                found,
            } => Self {
                expected,
                found,
                ..Self::new(2, name, "buffer is too short")
            },
            Error::Overflow { function } => Self::new(3, function, "value does not fit"),
            _ => Self::new(5, "internal", "conversion failed"),
        }
    }
}

fn finish(result: Result<(), Failure>, detail: *mut RmDetail) -> i32 {
    match result {
        Ok(()) => 0,
        Err(error) => {
            if !detail.is_null() {
                let value = RmDetail {
                    kind: error.kind,
                    argument: error.argument.as_ptr(),
                    argument_len: error.argument.len(),
                    reason: error.reason.as_ptr(),
                    reason_len: error.reason.len(),
                    expected: error.expected,
                    found: error.found,
                };
                // SAFETY: the C contract requires a writable, aligned detail object.
                unsafe { detail.write(value) };
            }
            error.kind
        }
    }
}

fn required<T>(pointer: *const T, name: &'static str) -> Result<(), Failure> {
    if pointer.is_null() {
        Err(Failure::new(4, name, "must not be null"))
    } else {
        Ok(())
    }
}

fn text<'a>(pointer: *const u8, length: usize) -> Result<&'a str, Failure> {
    required(pointer, "text")?;
    if length > isize::MAX.unsigned_abs() {
        return Err(Failure::new(2, "text", "length exceeds pointer range"));
    }
    // SAFETY: the C contract supplies a readable region for this call.
    let bytes = unsafe { slice::from_raw_parts(pointer, length) };
    str::from_utf8(bytes).map_err(|_| Failure::new(1, "text", "must contain UTF-8 text"))
}

fn publish_text(
    bytes: &[u8],
    out: *mut u8,
    size: usize,
    needed: *mut usize,
) -> Result<(), Failure> {
    required(needed, "needed")?;
    if out.is_null() && size == 0 {
        // SAFETY: needed is valid and writable by the C contract.
        unsafe { needed.write(bytes.len()) };
        return Ok(());
    }
    required(out, "out")?;
    if size < bytes.len() {
        return Err(Failure {
            expected: bytes.len(),
            found: size,
            ..Failure::new(2, "out", "buffer is too short")
        });
    }
    // SAFETY: out has enough writable bytes and cannot overlap stack storage.
    unsafe { ptr::copy_nonoverlapping(bytes.as_ptr(), out, bytes.len()) };
    // SAFETY: needed is a writable object disjoint from out by the C contract.
    unsafe { needed.write(bytes.len()) };
    Ok(())
}

struct RomanBuffer {
    bytes: [u8; 16],
    length: usize,
}

impl fmt::Write for RomanBuffer {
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

/// Writes UTF-8 bytes by the rule of [`ricemath_numconv::roman::write_roman`].
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_roman(2, out.as_mut_ptr(), out.len(),
///     &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"II");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_roman(
    value: u16,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = RomanBuffer {
                bytes: [0; 16],
                length: 0,
            };
            ricemath_numconv::roman::write_roman(value, &mut buffer).map_err(Failure::from)?;
            let bytes = buffer.bytes.get(..buffer.length).ok_or(Failure::new(
                5,
                "internal",
                "Roman buffer",
            ))?;
            publish_text(bytes, out, size, needed)
        })(),
        detail,
    )
}

/// Writes UTF-8 bytes by the rule of [`ricemath_numconv::write_cardinal`].
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_cardinal(RmI128::from(2), out.as_mut_ptr(), out.len(),
///     &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"two");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_cardinal(
    value: RmI128,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = [0; 1024];
            let rendered = ricemath_numconv::write_cardinal(value.value(), &mut buffer)
                .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)
        })(),
        detail,
    )
}

/// Writes UTF-8 bytes by the rule of [`ricemath_numconv::write_ordinal`].
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_ordinal(RmU128 { high: 0, low: 2 }, out.as_mut_ptr(), out.len(),
///     &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"second");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_ordinal(
    value: RmU128,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = [0; 1024];
            let rendered = ricemath_numconv::write_ordinal(value.value(), &mut buffer)
                .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)
        })(),
        detail,
    )
}

/// Writes UTF-8 bytes by the rule of [`ricemath_numconv::write_ordinal_number`].
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_ordinal_number(RmU128 { high: 0, low: 2 }, out.as_mut_ptr(), out.len(),
///     &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"2nd");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_ordinal_number(
    value: RmU128,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = [0; 1024];
            let rendered = ricemath_numconv::write_ordinal_number(value.value(), &mut buffer)
                .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)
        })(),
        detail,
    )
}

/// Writes UTF-8 bytes by the rule of [`ricemath_numconv::write_radix`].
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_radix(RmI128::from(2), 2, out.as_mut_ptr(), out.len(),
///     &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"10");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_radix(
    value: RmI128,
    base: u32,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = [0; 1024];
            let rendered = ricemath_numconv::write_radix(value.value(), base, &mut buffer)
                .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)
        })(),
        detail,
    )
}

/// Writes UTF-8 bytes by the rule of [`ricemath_numconv::write_negative_radix`].
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_negative_radix(RmI128::from(2), 2, out.as_mut_ptr(), out.len(),
///     &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"110");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_negative_radix(
    value: RmI128,
    base: u32,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = [0; 1024];
            let rendered = ricemath_numconv::write_negative_radix(value.value(), base, &mut buffer)
                .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)
        })(),
        detail,
    )
}

/// Writes UTF-8 bytes by the rule of [`ricemath_numconv::write_balanced_ternary`].
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_balanced_ternary(RmI128::from(2), out.as_mut_ptr(), out.len(),
///     &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"+-");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_balanced_ternary(
    value: RmI128,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = [0; 1024];
            let rendered = ricemath_numconv::write_balanced_ternary(value.value(), &mut buffer)
                .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)
        })(),
        detail,
    )
}

/// Parses an integer by the rule of [`ricemath_numconv::roman::parse_roman`].
///
/// # Errors
/// Returns invalid input, overflow, length, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let input = b"II";
/// let mut out = 0_u16;
/// // SAFETY: input and output are distinct live objects with valid storage.
/// let status = unsafe { rm_numconv_parse_roman(input.as_ptr(), input.len(),
///     &raw mut out, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(out, 2);
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_parse_roman(
    input: *const u8,
    length: usize,
    out: *mut u16,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            required(out, "out")?;
            let value = ricemath_numconv::roman::parse_roman(text(input, length)?)
                .map_err(Failure::from)?;
            // SAFETY: out is writable, aligned and disjoint by the C contract.
            unsafe { out.write(value) };
            Ok(())
        })(),
        detail,
    )
}

/// Parses an integer by the rule of [`ricemath_numconv::parse_cardinal`].
///
/// # Errors
/// Returns invalid input, overflow, length, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let input = b"two";
/// let mut out = RmI128::from(0);
/// // SAFETY: input and output are distinct live objects with valid storage.
/// let status = unsafe { rm_numconv_parse_cardinal(input.as_ptr(), input.len(),
///     &raw mut out, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(out, RmI128::from(2));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_parse_cardinal(
    input: *const u8,
    length: usize,
    out: *mut RmI128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            required(out, "out")?;
            let value =
                ricemath_numconv::parse_cardinal(text(input, length)?).map_err(Failure::from)?;
            // SAFETY: out is writable, aligned and disjoint by the C contract.
            unsafe { out.write(value.into()) };
            Ok(())
        })(),
        detail,
    )
}

/// Parses an integer by the rule of [`ricemath_numconv::parse_radix`].
///
/// # Errors
/// Returns invalid input, overflow, length, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let input = b"10";
/// let mut out = RmI128::from(0);
/// // SAFETY: input and output are distinct live objects with valid storage.
/// let status = unsafe { rm_numconv_parse_radix(input.as_ptr(), input.len(), 2,
///     &raw mut out, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(out, RmI128::from(2));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_parse_radix(
    input: *const u8,
    length: usize,
    base: u32,
    out: *mut RmI128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            required(out, "out")?;
            let value =
                ricemath_numconv::parse_radix(text(input, length)?, base).map_err(Failure::from)?;
            // SAFETY: out is writable, aligned and disjoint by the C contract.
            unsafe { out.write(value.into()) };
            Ok(())
        })(),
        detail,
    )
}

/// Parses an integer by the rule of [`ricemath_numconv::parse_negative_radix`].
///
/// # Errors
/// Returns invalid input, overflow, length, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let input = b"110";
/// let mut out = RmI128::from(0);
/// // SAFETY: input and output are distinct live objects with valid storage.
/// let status = unsafe { rm_numconv_parse_negative_radix(input.as_ptr(), input.len(), 2,
///     &raw mut out, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(out, RmI128::from(2));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_parse_negative_radix(
    input: *const u8,
    length: usize,
    base: u32,
    out: *mut RmI128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            required(out, "out")?;
            let value = ricemath_numconv::parse_negative_radix(text(input, length)?, base)
                .map_err(Failure::from)?;
            // SAFETY: out is writable, aligned and disjoint by the C contract.
            unsafe { out.write(value.into()) };
            Ok(())
        })(),
        detail,
    )
}

/// Parses an integer by the rule of [`ricemath_numconv::parse_balanced_ternary`].
///
/// # Errors
/// Returns invalid input, overflow, length, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let input = b"+-";
/// let mut out = RmI128::from(0);
/// // SAFETY: input and output are distinct live objects with valid storage.
/// let status = unsafe { rm_numconv_parse_balanced_ternary(input.as_ptr(), input.len(),
///     &raw mut out, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(out, RmI128::from(2));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_parse_balanced_ternary(
    input: *const u8,
    length: usize,
    out: *mut RmI128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            required(out, "out")?;
            let value = ricemath_numconv::parse_balanced_ternary(text(input, length)?)
                .map_err(Failure::from)?;
            // SAFETY: out is writable, aligned and disjoint by the C contract.
            unsafe { out.write(value.into()) };
            Ok(())
        })(),
        detail,
    )
}

impl From<u128> for RmU128 {
    fn from(value: u128) -> Self {
        let bytes = value.to_le_bytes();
        let mut low = [0; 8];
        let mut high = [0; 8];
        for (slot, byte) in low.iter_mut().chain(high.iter_mut()).zip(bytes) {
            *slot = byte;
        }
        Self {
            high: u64::from_le_bytes(high),
            low: u64::from_le_bytes(low),
        }
    }
}

fn write_one<T>(out: *mut T, value: T, name: &'static str) -> Result<(), Failure> {
    required(out, name)?;
    // SAFETY: out is writable, aligned and disjoint by the C contract.
    unsafe { out.write(value) };
    Ok(())
}

fn write_pair(num: *mut RmI128, den: *mut RmU128, value: (i128, u128)) -> Result<(), Failure> {
    required(num, "num")?;
    required(den, "den")?;
    // SAFETY: num is writable, aligned and disjoint by the C contract.
    unsafe { num.write(value.0.into()) };
    // SAFETY: den is writable, aligned and disjoint by the C contract.
    unsafe { den.write(value.1.into()) };
    Ok(())
}

fn rounding_of(code: u32) -> Result<ricemath_numconv::fraction::Rounding, Failure> {
    use ricemath_numconv::fraction::Rounding;
    match code {
        0 => Ok(Rounding::HalfEven),
        1 => Ok(Rounding::HalfUp),
        2 => Ok(Rounding::TowardZero),
        _ => Err(Failure::new(1, "rounding", "must be 0, 1 or 2")),
    }
}

/// Reads a decimal text and gives its exact fraction in lowest terms.
/// Fraction results are a signed numerator and an unsigned denominator, each in two 64-bit
/// halves. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.
///
/// # Errors
/// Returns invalid input, overflow, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let input = b"0.125";
/// let (mut num, mut den) = (RmI128::from(0), RmU128::from(0));
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_decimal_text_to_fraction(input.as_ptr(), input.len(),
///     &raw mut num, &raw mut den, core::ptr::null_mut()) };
/// assert_eq!((status, num, den.low), (0, RmI128::from(1), 8));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_decimal_text_to_fraction(
    input: *const u8,
    length: usize,
    num: *mut RmI128,
    den: *mut RmU128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let value = ricemath_numconv::fraction::decimal_text_to_fraction(text(input, length)?)
                .map_err(Failure::from)?;
            write_pair(num, den, value)
        })(),
        detail,
    )
}

/// Gives the exact fraction of a double, as in [`ricemath_numconv::fraction::float_to_fraction_exact`].
///
/// # Errors
/// Returns invalid input (not finite), overflow, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let (mut num, mut den) = (RmI128::from(0), RmU128::from(0));
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_float_to_fraction_exact(0.5, &raw mut num, &raw mut den,
///     core::ptr::null_mut()) };
/// assert_eq!((status, num, den.low), (0, RmI128::from(1), 2));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_float_to_fraction_exact(
    x: f64,
    num: *mut RmI128,
    den: *mut RmU128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let value =
                ricemath_numconv::fraction::float_to_fraction_exact(x).map_err(Failure::from)?;
            write_pair(num, den, value)
        })(),
        detail,
    )
}

/// Gives the best fraction of a double with a denominator up to `max_denominator`.
///
/// # Errors
/// Returns invalid input, overflow, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let (mut num, mut den) = (RmI128::from(0), RmU128::from(0));
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_best_fraction(3.141592653589793, 10, &raw mut num,
///     &raw mut den, core::ptr::null_mut()) };
/// assert_eq!((status, num, den.low), (0, RmI128::from(22), 7));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_best_fraction(
    x: f64,
    max_denominator: u64,
    num: *mut RmI128,
    den: *mut RmU128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let value = ricemath_numconv::fraction::best_fraction(x, max_denominator)
                .map_err(Failure::from)?;
            write_pair(num, den, value)
        })(),
        detail,
    )
}

/// Gives the best fraction of an exact fraction with a denominator up to `max_denominator`.
///
/// # Errors
/// Returns invalid input, overflow, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let (mut num, mut den) = (RmI128::from(0), RmU128::from(0));
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_best_fraction_exact(RmI128::from(333), RmU128 { high: 0, low: 1000 },
///     10, &raw mut num, &raw mut den, core::ptr::null_mut()) };
/// assert_eq!((status, num, den.low), (0, RmI128::from(1), 3));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_best_fraction_exact(
    in_num: RmI128,
    in_den: RmU128,
    max_denominator: u64,
    num: *mut RmI128,
    den: *mut RmU128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let value = ricemath_numconv::fraction::best_fraction_exact(
                in_num.value(),
                in_den.value(),
                max_denominator,
            )
            .map_err(Failure::from)?;
            write_pair(num, den, value)
        })(),
        detail,
    )
}

/// Gives the best fraction of a decimal text with a denominator up to `max_denominator`.
///
/// # Errors
/// Returns invalid input, overflow, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let input = b"0.333";
/// let (mut num, mut den) = (RmI128::from(0), RmU128::from(0));
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_best_fraction_text(input.as_ptr(), input.len(), 10,
///     &raw mut num, &raw mut den, core::ptr::null_mut()) };
/// assert_eq!((status, num, den.low), (0, RmI128::from(1), 3));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_best_fraction_text(
    input: *const u8,
    length: usize,
    max_denominator: u64,
    num: *mut RmI128,
    den: *mut RmU128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let value = ricemath_numconv::fraction::best_fraction_text(
                text(input, length)?,
                max_denominator,
            )
            .map_err(Failure::from)?;
            write_pair(num, den, value)
        })(),
        detail,
    )
}

/// Gives the whole part and the nearest fraction `num/den` of a double for a denominator `denominator`.
/// The numerator has the sign of the value.
///
/// # Errors
/// Returns invalid input, overflow, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let (mut whole, mut num, mut den) = (RmI128::from(0), RmI128::from(0), RmU128::from(0));
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_nearest_fraction_of(2.3, 16, &raw mut whole, &raw mut num,
///     &raw mut den, core::ptr::null_mut()) };
/// assert_eq!((status, whole, num, den.low), (0, RmI128::from(2), RmI128::from(5), 16));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_nearest_fraction_of(
    x: f64,
    denominator: u64,
    whole: *mut RmI128,
    num: *mut RmI128,
    den: *mut RmU128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let (w, n, d) = ricemath_numconv::fraction::nearest_fraction_of(x, denominator)
                .map_err(Failure::from)?;
            required(whole, "whole")?;
            write_pair(num, den, (n, d))?;
            // SAFETY: whole is writable, aligned and disjoint by the C contract.
            unsafe { whole.write(w.into()) };
            Ok(())
        })(),
        detail,
    )
}

/// Gives the error of the nearest fraction with the given denominator (fraction minus value).
///
/// # Errors
/// Returns invalid input, overflow, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = 0.0;
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_nearest_fraction_error(2.3, 16, &raw mut out,
///     core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert!((out + 0.0125).abs() < 1e-12);
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_nearest_fraction_error(
    x: f64,
    denominator: u64,
    out: *mut f64,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let value = ricemath_numconv::fraction::nearest_fraction_error(x, denominator)
                .map_err(Failure::from)?;
            write_one(out, value, "out")
        })(),
        detail,
    )
}

/// Writes a mixed number such as `133 15/26` as UTF-8 bytes.
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_mixed(RmI128::from(3473), RmU128 { high: 0, low: 26 },
///     out.as_mut_ptr(), out.len(), &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"133 15/26");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_mixed(
    num: RmI128,
    den: RmU128,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = [0; 1024];
            let rendered =
                ricemath_numconv::fraction::write_mixed(num.value(), den.value(), &mut buffer)
                    .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)
        })(),
        detail,
    )
}

/// Writes a fraction such as `37/16` as UTF-8 bytes.
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_fraction(RmI128::from(74), RmU128 { high: 0, low: 32 },
///     out.as_mut_ptr(), out.len(), &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"37/16");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_fraction(
    num: RmI128,
    den: RmU128,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = [0; 1024];
            let rendered =
                ricemath_numconv::fraction::write_fraction(num.value(), den.value(), &mut buffer)
                    .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)
        })(),
        detail,
    )
}

/// Reads `37/16`, `2 5/16` or an integer and gives the fraction in lowest terms.
///
/// # Errors
/// Returns invalid input, overflow, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let input = b"2 5/16";
/// let (mut num, mut den) = (RmI128::from(0), RmU128::from(0));
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_parse_fraction(input.as_ptr(), input.len(),
///     &raw mut num, &raw mut den, core::ptr::null_mut()) };
/// assert_eq!((status, num, den.low), (0, RmI128::from(37), 16));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_parse_fraction(
    input: *const u8,
    length: usize,
    num: *mut RmI128,
    den: *mut RmU128,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let value = ricemath_numconv::fraction::parse_fraction(text(input, length)?)
                .map_err(Failure::from)?;
            write_pair(num, den, value)
        })(),
        detail,
    )
}

/// Writes 1 to `out` when the decimal expansion of `1/den` ends, otherwise 0.
///
/// # Errors
/// Returns null pointer status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = 9;
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_is_terminating_decimal(RmU128 { high: 0, low: 8 },
///     &raw mut out, core::ptr::null_mut()) };
/// assert_eq!((status, out), (0, 1));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_is_terminating_decimal(
    den: RmU128,
    out: *mut u8,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        write_one(
            out,
            u8::from(ricemath_numconv::fraction::is_terminating_decimal(
                den.value(),
            )),
            "out",
        ),
        detail,
    )
}

/// Gives the number of decimal places that `1/den` needs, for a terminating denominator.
///
/// # Errors
/// Returns invalid input, overflow, null pointer, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = 0;
/// // SAFETY: all pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_decimal_digits_needed(RmU128 { high: 0, low: 8 },
///     &raw mut out, core::ptr::null_mut()) };
/// assert_eq!((status, out), (0, 3));
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_decimal_digits_needed(
    den: RmU128,
    out: *mut u32,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let value = ricemath_numconv::fraction::decimal_digits_needed(den.value())
                .map_err(Failure::from)?;
            write_one(out, value, "out")
        })(),
        detail,
    )
}

/// Writes `num/den` as decimal text with `digits` places. `rounding` is 0 (half even),
/// 1 (half up) or 2 (toward zero). `exact` gets 1 when no digit was lost.
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let (mut needed, mut exact) = (0, 9);
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_fraction_to_decimal_text(RmI128::from(2),
///     RmU128 { high: 0, low: 3 }, 2, 0, out.as_mut_ptr(), out.len(), &raw mut needed,
///     &raw mut exact, core::ptr::null_mut()) };
/// assert_eq!((status, exact), (0, 0));
/// assert_eq!(&out[..needed], b"0.67");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_fraction_to_decimal_text(
    num: RmI128,
    den: RmU128,
    digits: u32,
    rounding: u32,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    exact: *mut u8,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            required(exact, "exact")?;
            let mode = rounding_of(rounding)?;
            let mut buffer = [0; 1024];
            let (rendered, is_exact) = ricemath_numconv::fraction::fraction_to_decimal_text(
                num.value(),
                den.value(),
                digits,
                mode,
                &mut buffer,
            )
            .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)?;
            if !(out.is_null() && size == 0) {
                // SAFETY: exact is writable and disjoint by the C contract.
                unsafe { exact.write(u8::from(is_exact)) };
            }
            Ok(())
        })(),
        detail,
    )
}

/// Writes inches as feet, inches and a fraction such as `5' 3 7/16"`.
/// A null buffer with zero size queries the required count.
///
/// # Errors
/// Returns invalid input, length, null pointer, overflow, or internal status.
/// On error, only the optional detail changes.
///
/// # Safety
/// Pointers must meet the storage and disjointness rules in `docs/c-api.md`.
///
/// # Examples
/// ```
/// use ricemath_numconv_capi::*;
/// let mut out = [0; 32];
/// let mut needed = 0;
/// // SAFETY: all output pointers refer to distinct live objects.
/// let status = unsafe { rm_numconv_write_feet_inches(63.44, 16, out.as_mut_ptr(), out.len(),
///     &raw mut needed, core::ptr::null_mut()) };
/// assert_eq!(status, 0);
/// assert_eq!(&out[..needed], b"5' 3 7/16\"");
/// ```
// SAFETY: this unique symbol has the C signature in the generated header.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_numconv_write_feet_inches(
    total_inches: f64,
    denominator: u64,
    out: *mut u8,
    size: usize,
    needed: *mut usize,
    detail: *mut RmDetail,
) -> i32 {
    finish(
        (|| {
            let mut buffer = [0; 1024];
            let rendered = ricemath_numconv::fraction::write_feet_inches(
                total_inches,
                denominator,
                &mut buffer,
            )
            .map_err(Failure::from)?;
            publish_text(rendered.as_bytes(), out, size, needed)
        })(),
        detail,
    )
}

/// A reduced exact ratio with signed 64-bit fields. A zero denominator is invalid.
#[repr(C)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RmRatio {
    /// Signed numerator.
    pub num: i64,
    /// Signed denominator on input; positive on output.
    pub den: i64,
}

fn integer_real(value: i64) -> Result<f64, Failure> {
    use ricemath_numconv::ExactNumber;
    value
        .to_f64()
        .ok_or(Failure::new(1, "x", "integer is not exact in f64"))
}

fn ratio_real(value: RmRatio) -> Result<f64, Failure> {
    let fraction = ricemath_numconv::Fraction::new(i128::from(value.num), i128::from(value.den))
        .ok_or(Failure::new(1, "x", "denominator must not be zero"))?;
    if fraction.denom() == 1 {
        let magnitude = fraction.numer().unsigned_abs();
        if 128 - magnitude.leading_zeros() > 53 + magnitude.trailing_zeros() {
            return Err(Failure::new(1, "x", "integer is not exact in f64"));
        }
    }
    fraction
        .to_float::<f64>()
        .ok_or(Failure::new(3, "x", "ratio does not fit f64"))
}

fn narrow_ratio(num: i128, den: u128) -> Result<RmRatio, Failure> {
    let overflow = || Failure::new(3, "out", "ratio does not fit signed 64-bit fields");
    let den = i128::try_from(den).map_err(|_| overflow())?;
    let fraction = ricemath_numconv::Fraction::new(num, den).ok_or_else(overflow)?;
    Ok(RmRatio {
        num: i64::try_from(fraction.numer()).map_err(|_| overflow())?,
        den: i64::try_from(fraction.denom()).map_err(|_| overflow())?,
    })
}

fn mixed_ratio(value: (i128, i128, u128)) -> Result<RmRatio, Failure> {
    let overflow = || Failure::new(3, "out", "mixed ratio does not fit");
    let den = i128::try_from(value.2).map_err(|_| overflow())?;
    let num = value
        .0
        .checked_mul(den)
        .and_then(|n| n.checked_add(value.1))
        .ok_or_else(overflow)?;
    narrow_ratio(num, value.2)
}

fn real_ratio(value: f64) -> Result<RmRatio, Failure> {
    let (num, den) =
        ricemath_numconv::fraction::float_to_fraction_exact(value).map_err(Failure::from)?;
    narrow_ratio(num, den)
}

#[rustfmt::skip]
#[path = "generated/number_forms.rs"]
mod number_forms;
pub use number_forms::*;
