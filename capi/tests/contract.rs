//! Tests for the C boundary.
use ricemath_numconv_capi::{RmI128, rm_numconv_write_radix};

#[test]
fn writer_matches_rust() {
    let mut out = [0; 129];
    let mut needed = 0;
    // SAFETY: all output pointers refer to distinct live objects.
    let status = unsafe {
        rm_numconv_write_radix(
            RmI128 {
                high: -1,
                low: u64::MAX,
            },
            16,
            out.as_mut_ptr(),
            out.len(),
            &raw mut needed,
            core::ptr::null_mut(),
        )
    };
    assert_eq!(status, 0);
    assert_eq!(&out[..needed], b"-1");
}
