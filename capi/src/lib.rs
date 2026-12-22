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
