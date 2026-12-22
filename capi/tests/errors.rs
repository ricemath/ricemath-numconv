//! Error and pointer contracts for each C export.
use core::ptr;
use ricemath_numconv_capi::*;

#[cfg(test)]
fn detail() -> RmDetail {
    RmDetail {
        kind: 0,
        argument: ptr::null(),
        argument_len: 0,
        reason: ptr::null(),
        reason_len: 0,
        expected: 0,
        found: 0,
    }
}

#[cfg(test)]
fn check_detail(value: &RmDetail, kind: i32, argument: &str) {
    assert_eq!(value.kind, kind);
    assert!(value.reason_len > 0);
    // SAFETY: error detail points to static UTF-8 bytes from the library.
    let bytes = unsafe { core::slice::from_raw_parts(value.argument, value.argument_len) };
    assert_eq!(bytes, argument.as_bytes());
}

#[test]
fn roman_writer_pointer_and_buffer_contract() {
    let mut count = 777;
    let mut error = detail();
    // SAFETY: null out with zero size requests only the required count.
    let status =
        unsafe { rm_numconv_write_roman(1, ptr::null_mut(), 0, &raw mut count, &raw mut error) };
    assert_eq!(status, 0);
    let required = count;
    for size in 0..required {
        let mut out = [0xa5; 1024];
        count = 777;
        // SAFETY: out, count and detail are valid and disjoint.
        let status = unsafe {
            rm_numconv_write_roman(1, out.as_mut_ptr(), size, &raw mut count, &raw mut error)
        };
        assert_eq!(status, 2);
        check_detail(&error, 2, "out");
        assert_eq!(error.expected, required);
        assert_eq!(error.found, size);
        assert_eq!(out, [0xa5; 1024]);
        assert_eq!(count, 777);
    }
    // SAFETY: null out with nonzero size is rejected before writes.
    let status =
        unsafe { rm_numconv_write_roman(1, ptr::null_mut(), 1, &raw mut count, &raw mut error) };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    assert_eq!(count, 777);
    let mut out = [0xa5; 1024];
    // SAFETY: null count is rejected; the other pointers are valid.
    let status = unsafe {
        rm_numconv_write_roman(
            1,
            out.as_mut_ptr(),
            out.len(),
            ptr::null_mut(),
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "needed");
    assert_eq!(out, [0xa5; 1024]);
    // SAFETY: null count is also rejected in the count-only query.
    let status =
        unsafe { rm_numconv_write_roman(1, ptr::null_mut(), 0, ptr::null_mut(), ptr::null_mut()) };
    assert_eq!(status, 4);
}

#[test]
fn roman_invalid_value_preserves_output() {
    let mut out = [0xa5; 1024];
    let mut count = 777;
    let mut error = detail();
    // SAFETY: all output objects are valid and disjoint.
    let status = unsafe {
        rm_numconv_write_roman(
            0,
            out.as_mut_ptr(),
            out.len(),
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 1);
    check_detail(&error, 1, "value");
    assert_eq!(out, [0xa5; 1024]);
    assert_eq!(count, 777);
}

#[test]
fn cardinal_writer_pointer_and_buffer_contract() {
    let mut count = 777;
    let mut error = detail();
    // SAFETY: null out with zero size requests only the required count.
    let status = unsafe {
        rm_numconv_write_cardinal(
            RmI128::from(i128::MIN),
            ptr::null_mut(),
            0,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 0);
    let required = count;
    for size in 0..required {
        let mut out = [0xa5; 1024];
        count = 777;
        // SAFETY: out, count and detail are valid and disjoint.
        let status = unsafe {
            rm_numconv_write_cardinal(
                RmI128::from(i128::MIN),
                out.as_mut_ptr(),
                size,
                &raw mut count,
                &raw mut error,
            )
        };
        assert_eq!(status, 2);
        check_detail(&error, 2, "out");
        assert_eq!(error.expected, required);
        assert_eq!(error.found, size);
        assert_eq!(out, [0xa5; 1024]);
        assert_eq!(count, 777);
    }
    // SAFETY: null out with nonzero size is rejected before writes.
    let status = unsafe {
        rm_numconv_write_cardinal(
            RmI128::from(i128::MIN),
            ptr::null_mut(),
            1,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    assert_eq!(count, 777);
    let mut out = [0xa5; 1024];
    // SAFETY: null count is rejected; the other pointers are valid.
    let status = unsafe {
        rm_numconv_write_cardinal(
            RmI128::from(i128::MIN),
            out.as_mut_ptr(),
            out.len(),
            ptr::null_mut(),
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "needed");
    assert_eq!(out, [0xa5; 1024]);
    // SAFETY: null count is also rejected in the count-only query.
    let status = unsafe {
        rm_numconv_write_cardinal(
            RmI128::from(i128::MIN),
            ptr::null_mut(),
            0,
            ptr::null_mut(),
            ptr::null_mut(),
        )
    };
    assert_eq!(status, 4);
}

#[test]
fn ordinal_writer_pointer_and_buffer_contract() {
    let mut count = 777;
    let mut error = detail();
    // SAFETY: null out with zero size requests only the required count.
    let status = unsafe {
        rm_numconv_write_ordinal(
            RmU128 {
                high: u64::MAX,
                low: u64::MAX,
            },
            ptr::null_mut(),
            0,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 0);
    let required = count;
    for size in 0..required {
        let mut out = [0xa5; 1024];
        count = 777;
        // SAFETY: out, count and detail are valid and disjoint.
        let status = unsafe {
            rm_numconv_write_ordinal(
                RmU128 {
                    high: u64::MAX,
                    low: u64::MAX,
                },
                out.as_mut_ptr(),
                size,
                &raw mut count,
                &raw mut error,
            )
        };
        assert_eq!(status, 2);
        check_detail(&error, 2, "out");
        assert_eq!(error.expected, required);
        assert_eq!(error.found, size);
        assert_eq!(out, [0xa5; 1024]);
        assert_eq!(count, 777);
    }
    // SAFETY: null out with nonzero size is rejected before writes.
    let status = unsafe {
        rm_numconv_write_ordinal(
            RmU128 {
                high: u64::MAX,
                low: u64::MAX,
            },
            ptr::null_mut(),
            1,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    assert_eq!(count, 777);
    let mut out = [0xa5; 1024];
    // SAFETY: null count is rejected; the other pointers are valid.
    let status = unsafe {
        rm_numconv_write_ordinal(
            RmU128 {
                high: u64::MAX,
                low: u64::MAX,
            },
            out.as_mut_ptr(),
            out.len(),
            ptr::null_mut(),
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "needed");
    assert_eq!(out, [0xa5; 1024]);
    // SAFETY: null count is also rejected in the count-only query.
    let status = unsafe {
        rm_numconv_write_ordinal(
            RmU128 {
                high: u64::MAX,
                low: u64::MAX,
            },
            ptr::null_mut(),
            0,
            ptr::null_mut(),
            ptr::null_mut(),
        )
    };
    assert_eq!(status, 4);
}

#[test]
fn ordinal_number_writer_pointer_and_buffer_contract() {
    let mut count = 777;
    let mut error = detail();
    // SAFETY: null out with zero size requests only the required count.
    let status = unsafe {
        rm_numconv_write_ordinal_number(
            RmU128 {
                high: u64::MAX,
                low: u64::MAX,
            },
            ptr::null_mut(),
            0,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 0);
    let required = count;
    for size in 0..required {
        let mut out = [0xa5; 1024];
        count = 777;
        // SAFETY: out, count and detail are valid and disjoint.
        let status = unsafe {
            rm_numconv_write_ordinal_number(
                RmU128 {
                    high: u64::MAX,
                    low: u64::MAX,
                },
                out.as_mut_ptr(),
                size,
                &raw mut count,
                &raw mut error,
            )
        };
        assert_eq!(status, 2);
        check_detail(&error, 2, "out");
        assert_eq!(error.expected, required);
        assert_eq!(error.found, size);
        assert_eq!(out, [0xa5; 1024]);
        assert_eq!(count, 777);
    }
    // SAFETY: null out with nonzero size is rejected before writes.
    let status = unsafe {
        rm_numconv_write_ordinal_number(
            RmU128 {
                high: u64::MAX,
                low: u64::MAX,
            },
            ptr::null_mut(),
            1,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    assert_eq!(count, 777);
    let mut out = [0xa5; 1024];
    // SAFETY: null count is rejected; the other pointers are valid.
    let status = unsafe {
        rm_numconv_write_ordinal_number(
            RmU128 {
                high: u64::MAX,
                low: u64::MAX,
            },
            out.as_mut_ptr(),
            out.len(),
            ptr::null_mut(),
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "needed");
    assert_eq!(out, [0xa5; 1024]);
    // SAFETY: null count is also rejected in the count-only query.
    let status = unsafe {
        rm_numconv_write_ordinal_number(
            RmU128 {
                high: u64::MAX,
                low: u64::MAX,
            },
            ptr::null_mut(),
            0,
            ptr::null_mut(),
            ptr::null_mut(),
        )
    };
    assert_eq!(status, 4);
}

#[test]
fn radix_writer_pointer_and_buffer_contract() {
    let mut count = 777;
    let mut error = detail();
    // SAFETY: null out with zero size requests only the required count.
    let status = unsafe {
        rm_numconv_write_radix(
            RmI128::from(i128::MIN),
            2,
            ptr::null_mut(),
            0,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 0);
    let required = count;
    for size in 0..required {
        let mut out = [0xa5; 1024];
        count = 777;
        // SAFETY: out, count and detail are valid and disjoint.
        let status = unsafe {
            rm_numconv_write_radix(
                RmI128::from(i128::MIN),
                2,
                out.as_mut_ptr(),
                size,
                &raw mut count,
                &raw mut error,
            )
        };
        assert_eq!(status, 2);
        check_detail(&error, 2, "out");
        assert_eq!(error.expected, required);
        assert_eq!(error.found, size);
        assert_eq!(out, [0xa5; 1024]);
        assert_eq!(count, 777);
    }
    // SAFETY: null out with nonzero size is rejected before writes.
    let status = unsafe {
        rm_numconv_write_radix(
            RmI128::from(i128::MIN),
            2,
            ptr::null_mut(),
            1,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    assert_eq!(count, 777);
    let mut out = [0xa5; 1024];
    // SAFETY: null count is rejected; the other pointers are valid.
    let status = unsafe {
        rm_numconv_write_radix(
            RmI128::from(i128::MIN),
            2,
            out.as_mut_ptr(),
            out.len(),
            ptr::null_mut(),
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "needed");
    assert_eq!(out, [0xa5; 1024]);
    // SAFETY: null count is also rejected in the count-only query.
    let status = unsafe {
        rm_numconv_write_radix(
            RmI128::from(i128::MIN),
            2,
            ptr::null_mut(),
            0,
            ptr::null_mut(),
            ptr::null_mut(),
        )
    };
    assert_eq!(status, 4);
}

#[test]
fn radix_invalid_value_preserves_output() {
    let mut out = [0xa5; 1024];
    let mut count = 777;
    let mut error = detail();
    // SAFETY: all output objects are valid and disjoint.
    let status = unsafe {
        rm_numconv_write_radix(
            RmI128::from(0),
            37,
            out.as_mut_ptr(),
            out.len(),
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 1);
    check_detail(&error, 1, "base");
    assert_eq!(out, [0xa5; 1024]);
    assert_eq!(count, 777);
}

#[test]
fn negative_radix_writer_pointer_and_buffer_contract() {
    let mut count = 777;
    let mut error = detail();
    // SAFETY: null out with zero size requests only the required count.
    let status = unsafe {
        rm_numconv_write_negative_radix(
            RmI128::from(i128::MIN),
            2,
            ptr::null_mut(),
            0,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 0);
    let required = count;
    for size in 0..required {
        let mut out = [0xa5; 1024];
        count = 777;
        // SAFETY: out, count and detail are valid and disjoint.
        let status = unsafe {
            rm_numconv_write_negative_radix(
                RmI128::from(i128::MIN),
                2,
                out.as_mut_ptr(),
                size,
                &raw mut count,
                &raw mut error,
            )
        };
        assert_eq!(status, 2);
        check_detail(&error, 2, "out");
        assert_eq!(error.expected, required);
        assert_eq!(error.found, size);
        assert_eq!(out, [0xa5; 1024]);
        assert_eq!(count, 777);
    }
    // SAFETY: null out with nonzero size is rejected before writes.
    let status = unsafe {
        rm_numconv_write_negative_radix(
            RmI128::from(i128::MIN),
            2,
            ptr::null_mut(),
            1,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    assert_eq!(count, 777);
    let mut out = [0xa5; 1024];
    // SAFETY: null count is rejected; the other pointers are valid.
    let status = unsafe {
        rm_numconv_write_negative_radix(
            RmI128::from(i128::MIN),
            2,
            out.as_mut_ptr(),
            out.len(),
            ptr::null_mut(),
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "needed");
    assert_eq!(out, [0xa5; 1024]);
    // SAFETY: null count is also rejected in the count-only query.
    let status = unsafe {
        rm_numconv_write_negative_radix(
            RmI128::from(i128::MIN),
            2,
            ptr::null_mut(),
            0,
            ptr::null_mut(),
            ptr::null_mut(),
        )
    };
    assert_eq!(status, 4);
}

#[test]
fn negative_radix_invalid_value_preserves_output() {
    let mut out = [0xa5; 1024];
    let mut count = 777;
    let mut error = detail();
    // SAFETY: all output objects are valid and disjoint.
    let status = unsafe {
        rm_numconv_write_negative_radix(
            RmI128::from(0),
            37,
            out.as_mut_ptr(),
            out.len(),
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 1);
    check_detail(&error, 1, "base");
    assert_eq!(out, [0xa5; 1024]);
    assert_eq!(count, 777);
}

#[test]
fn balanced_ternary_writer_pointer_and_buffer_contract() {
    let mut count = 777;
    let mut error = detail();
    // SAFETY: null out with zero size requests only the required count.
    let status = unsafe {
        rm_numconv_write_balanced_ternary(
            RmI128::from(i128::MIN),
            ptr::null_mut(),
            0,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 0);
    let required = count;
    for size in 0..required {
        let mut out = [0xa5; 1024];
        count = 777;
        // SAFETY: out, count and detail are valid and disjoint.
        let status = unsafe {
            rm_numconv_write_balanced_ternary(
                RmI128::from(i128::MIN),
                out.as_mut_ptr(),
                size,
                &raw mut count,
                &raw mut error,
            )
        };
        assert_eq!(status, 2);
        check_detail(&error, 2, "out");
        assert_eq!(error.expected, required);
        assert_eq!(error.found, size);
        assert_eq!(out, [0xa5; 1024]);
        assert_eq!(count, 777);
    }
    // SAFETY: null out with nonzero size is rejected before writes.
    let status = unsafe {
        rm_numconv_write_balanced_ternary(
            RmI128::from(i128::MIN),
            ptr::null_mut(),
            1,
            &raw mut count,
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    assert_eq!(count, 777);
    let mut out = [0xa5; 1024];
    // SAFETY: null count is rejected; the other pointers are valid.
    let status = unsafe {
        rm_numconv_write_balanced_ternary(
            RmI128::from(i128::MIN),
            out.as_mut_ptr(),
            out.len(),
            ptr::null_mut(),
            &raw mut error,
        )
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "needed");
    assert_eq!(out, [0xa5; 1024]);
    // SAFETY: null count is also rejected in the count-only query.
    let status = unsafe {
        rm_numconv_write_balanced_ternary(
            RmI128::from(i128::MIN),
            ptr::null_mut(),
            0,
            ptr::null_mut(),
            ptr::null_mut(),
        )
    };
    assert_eq!(status, 4);
}

#[test]
fn roman_parser_rejects_null_and_invalid_text() {
    let sentinel = 42;
    let mut out = sentinel;
    let mut error = detail();
    // SAFETY: null input is rejected before any read.
    let status = unsafe { rm_numconv_parse_roman(ptr::null(), 0, &raw mut out, &raw mut error) };
    assert_eq!(status, 4);
    check_detail(&error, 4, "text");
    assert_eq!(out, sentinel);
    // SAFETY: null output is rejected before writes; input has zero bytes.
    let status =
        unsafe { rm_numconv_parse_roman(b"".as_ptr(), 0, ptr::null_mut(), &raw mut error) };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    for input in [b"".as_slice(), b"?", &[0xff], b"one\0"] {
        // SAFETY: input and output are valid distinct live objects.
        let status = unsafe {
            rm_numconv_parse_roman(input.as_ptr(), input.len(), &raw mut out, &raw mut error)
        };
        assert_eq!(status, 1);
        check_detail(&error, 1, "text");
        assert_eq!(out, sentinel);
    }
    // SAFETY: an excessive length is rejected before reading input.
    let status =
        unsafe { rm_numconv_parse_roman(b"".as_ptr(), usize::MAX, &raw mut out, &raw mut error) };
    assert_eq!(status, 2);
    check_detail(&error, 2, "text");
    assert_eq!(out, sentinel);
}

#[test]
fn cardinal_parser_rejects_null_and_invalid_text() {
    let sentinel = RmI128 { high: 12, low: 34 };
    let mut out = sentinel;
    let mut error = detail();
    // SAFETY: null input is rejected before any read.
    let status = unsafe { rm_numconv_parse_cardinal(ptr::null(), 0, &raw mut out, &raw mut error) };
    assert_eq!(status, 4);
    check_detail(&error, 4, "text");
    assert_eq!(out, sentinel);
    // SAFETY: null output is rejected before writes; input has zero bytes.
    let status =
        unsafe { rm_numconv_parse_cardinal(b"".as_ptr(), 0, ptr::null_mut(), &raw mut error) };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    for input in [b"".as_slice(), b"?", &[0xff], b"one\0"] {
        // SAFETY: input and output are valid distinct live objects.
        let status = unsafe {
            rm_numconv_parse_cardinal(input.as_ptr(), input.len(), &raw mut out, &raw mut error)
        };
        assert_eq!(status, 1);
        check_detail(&error, 1, "text");
        assert_eq!(out, sentinel);
    }
    // SAFETY: an excessive length is rejected before reading input.
    let status = unsafe {
        rm_numconv_parse_cardinal(b"".as_ptr(), usize::MAX, &raw mut out, &raw mut error)
    };
    assert_eq!(status, 2);
    check_detail(&error, 2, "text");
    assert_eq!(out, sentinel);
}

#[test]
fn cardinal_overflow_preserves_output() {
    let input = "nine hundred ninety-nine undecillion";
    let mut out = RmI128 { high: 12, low: 34 };
    let mut error = detail();
    // SAFETY: input and output are valid distinct live objects.
    let status = unsafe {
        rm_numconv_parse_cardinal(input.as_ptr(), input.len(), &raw mut out, &raw mut error)
    };
    assert_eq!(status, 3);
    check_detail(&error, 3, "parse_cardinal");
    assert_eq!(out, RmI128 { high: 12, low: 34 });
}

#[test]
fn radix_parser_rejects_null_and_invalid_text() {
    let sentinel = RmI128 { high: 12, low: 34 };
    let mut out = sentinel;
    let mut error = detail();
    // SAFETY: null input is rejected before any read.
    let status =
        unsafe { rm_numconv_parse_radix(ptr::null(), 0, 10, &raw mut out, &raw mut error) };
    assert_eq!(status, 4);
    check_detail(&error, 4, "text");
    assert_eq!(out, sentinel);
    // SAFETY: null output is rejected before writes; input has zero bytes.
    let status =
        unsafe { rm_numconv_parse_radix(b"".as_ptr(), 0, 10, ptr::null_mut(), &raw mut error) };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    for input in [b"".as_slice(), b"?", &[0xff], b"one\0"] {
        // SAFETY: input and output are valid distinct live objects.
        let status = unsafe {
            rm_numconv_parse_radix(
                input.as_ptr(),
                input.len(),
                10,
                &raw mut out,
                &raw mut error,
            )
        };
        assert_eq!(status, 1);
        check_detail(&error, 1, "text");
        assert_eq!(out, sentinel);
    }
    // SAFETY: an excessive length is rejected before reading input.
    let status = unsafe {
        rm_numconv_parse_radix(b"".as_ptr(), usize::MAX, 10, &raw mut out, &raw mut error)
    };
    assert_eq!(status, 2);
    check_detail(&error, 2, "text");
    assert_eq!(out, sentinel);
}

#[test]
fn radix_overflow_preserves_output() {
    let input = &"9".repeat(200);
    let mut out = RmI128 { high: 12, low: 34 };
    let mut error = detail();
    // SAFETY: input and output are valid distinct live objects.
    let status = unsafe {
        rm_numconv_parse_radix(
            input.as_ptr(),
            input.len(),
            10,
            &raw mut out,
            &raw mut error,
        )
    };
    assert_eq!(status, 3);
    check_detail(&error, 3, "parse_radix");
    assert_eq!(out, RmI128 { high: 12, low: 34 });
}

#[test]
fn negative_radix_parser_rejects_null_and_invalid_text() {
    let sentinel = RmI128 { high: 12, low: 34 };
    let mut out = sentinel;
    let mut error = detail();
    // SAFETY: null input is rejected before any read.
    let status = unsafe {
        rm_numconv_parse_negative_radix(ptr::null(), 0, 10, &raw mut out, &raw mut error)
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "text");
    assert_eq!(out, sentinel);
    // SAFETY: null output is rejected before writes; input has zero bytes.
    let status = unsafe {
        rm_numconv_parse_negative_radix(b"".as_ptr(), 0, 10, ptr::null_mut(), &raw mut error)
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    for input in [b"".as_slice(), b"?", &[0xff], b"one\0"] {
        // SAFETY: input and output are valid distinct live objects.
        let status = unsafe {
            rm_numconv_parse_negative_radix(
                input.as_ptr(),
                input.len(),
                10,
                &raw mut out,
                &raw mut error,
            )
        };
        assert_eq!(status, 1);
        check_detail(&error, 1, "text");
        assert_eq!(out, sentinel);
    }
    // SAFETY: an excessive length is rejected before reading input.
    let status = unsafe {
        rm_numconv_parse_negative_radix(b"".as_ptr(), usize::MAX, 10, &raw mut out, &raw mut error)
    };
    assert_eq!(status, 2);
    check_detail(&error, 2, "text");
    assert_eq!(out, sentinel);
}

#[test]
fn negative_radix_overflow_preserves_output() {
    let input = &"9".repeat(200);
    let mut out = RmI128 { high: 12, low: 34 };
    let mut error = detail();
    // SAFETY: input and output are valid distinct live objects.
    let status = unsafe {
        rm_numconv_parse_negative_radix(
            input.as_ptr(),
            input.len(),
            10,
            &raw mut out,
            &raw mut error,
        )
    };
    assert_eq!(status, 3);
    check_detail(&error, 3, "parse_negative_radix");
    assert_eq!(out, RmI128 { high: 12, low: 34 });
}

#[test]
fn balanced_ternary_parser_rejects_null_and_invalid_text() {
    let sentinel = RmI128 { high: 12, low: 34 };
    let mut out = sentinel;
    let mut error = detail();
    // SAFETY: null input is rejected before any read.
    let status =
        unsafe { rm_numconv_parse_balanced_ternary(ptr::null(), 0, &raw mut out, &raw mut error) };
    assert_eq!(status, 4);
    check_detail(&error, 4, "text");
    assert_eq!(out, sentinel);
    // SAFETY: null output is rejected before writes; input has zero bytes.
    let status = unsafe {
        rm_numconv_parse_balanced_ternary(b"".as_ptr(), 0, ptr::null_mut(), &raw mut error)
    };
    assert_eq!(status, 4);
    check_detail(&error, 4, "out");
    for input in [b"".as_slice(), b"?", &[0xff], b"one\0"] {
        // SAFETY: input and output are valid distinct live objects.
        let status = unsafe {
            rm_numconv_parse_balanced_ternary(
                input.as_ptr(),
                input.len(),
                &raw mut out,
                &raw mut error,
            )
        };
        assert_eq!(status, 1);
        check_detail(&error, 1, "text");
        assert_eq!(out, sentinel);
    }
    // SAFETY: an excessive length is rejected before reading input.
    let status = unsafe {
        rm_numconv_parse_balanced_ternary(b"".as_ptr(), usize::MAX, &raw mut out, &raw mut error)
    };
    assert_eq!(status, 2);
    check_detail(&error, 2, "text");
    assert_eq!(out, sentinel);
}

#[test]
fn balanced_ternary_overflow_preserves_output() {
    let input = &"+".repeat(200);
    let mut out = RmI128 { high: 12, low: 34 };
    let mut error = detail();
    // SAFETY: input and output are valid distinct live objects.
    let status = unsafe {
        rm_numconv_parse_balanced_ternary(input.as_ptr(), input.len(), &raw mut out, &raw mut error)
    };
    assert_eq!(status, 3);
    check_detail(&error, 3, "parse_balanced_ternary");
    assert_eq!(out, RmI128 { high: 12, low: 34 });
}
