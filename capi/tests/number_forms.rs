//! Number form coverage and checked input conversion at the C boundary.
use core::ptr::null_mut;
use ricemath_numconv_capi::*;

#[test]
fn rounded_integer_rejects_loss() {
    let mut out = RmRatio { num: 7, den: 9 };
    // SAFETY: out is writable and detail is optional.
    let status = unsafe {
        rm_numconv_best_fraction_i64(9_007_199_254_740_993, 10, &raw mut out, null_mut())
    };
    assert_ne!(status, 0);
    assert_eq!(out, RmRatio { num: 7, den: 9 });
}
