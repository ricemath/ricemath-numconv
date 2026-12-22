//! Tests for the C boundary.
use ricemath_numconv_capi::*;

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

#[test]
fn every_public_function_has_export() {
    let exports = include_str!("../src/lib.rs");
    for source in [
        include_str!("../../src/roman.rs"),
        include_str!("../../src/words.rs"),
        include_str!("../../src/parse.rs"),
        include_str!("../../src/radix.rs"),
    ] {
        for line in source
            .lines()
            .filter_map(|line| line.strip_prefix("pub fn "))
        {
            let name = line.split(['(', '<']).next().unwrap();
            assert!(
                exports.contains(&format!("fn rm_numconv_{name}(")),
                "{name}"
            );
        }
    }
}

#[cfg(test)]
fn fixture_rows(function: &str) -> impl Iterator<Item = Vec<&'static str>> {
    include_str!("../../tests/fixtures/values.tsv")
        .lines()
        .skip(2)
        .map(|line| line.split('\t').collect::<Vec<_>>())
        .filter(move |fields| fields[0] == function)
}

#[test]
fn fixtures_cardinal_match_exports_and_rust_bits() {
    for fields in fixture_rows("cardinal") {
        let args: Vec<_> = fields[1].split(';').collect();
        let value: i128 = args[0].parse().unwrap();
        let mut rust = [0; 1024];
        let expected = ricemath_numconv::write_cardinal(value, &mut rust).unwrap();
        let mut actual = [0xa5; 1024];
        let mut needed = usize::MAX;
        // SAFETY: output pointers name distinct live objects with sufficient storage.
        let status = unsafe {
            rm_numconv_write_cardinal(
                value.into(),
                actual.as_mut_ptr(),
                actual.len(),
                &raw mut needed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(&actual[..needed], expected.as_bytes());
        assert_eq!(&actual[..needed], fields[3].as_bytes());
        assert!(actual[needed..].iter().all(|byte| *byte == 0xa5));
        let mut parsed = RmI128 { high: 12, low: 34 };
        // SAFETY: input is readable and parsed is a distinct writable object.
        let status = unsafe {
            rm_numconv_parse_cardinal(
                expected.as_ptr(),
                expected.len(),
                &raw mut parsed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(parsed, RmI128::from(value));
    }
}

#[test]
fn fixtures_ordinal_match_exports_and_rust_bits() {
    for fields in fixture_rows("ordinal") {
        let args: Vec<_> = fields[1].split(';').collect();
        let value: u128 = args[0].parse().unwrap();
        let mut rust = [0; 1024];
        let expected = ricemath_numconv::write_ordinal(value, &mut rust).unwrap();
        let mut actual = [0xa5; 1024];
        let mut needed = usize::MAX;
        // SAFETY: output pointers name distinct live objects with sufficient storage.
        let status = unsafe {
            rm_numconv_write_ordinal(
                RmU128 {
                    high: u64::try_from(value >> 64).unwrap(),
                    low: u64::try_from(value & u128::from(u64::MAX)).unwrap(),
                },
                actual.as_mut_ptr(),
                actual.len(),
                &raw mut needed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(&actual[..needed], expected.as_bytes());
        assert_eq!(&actual[..needed], fields[3].as_bytes());
        assert!(actual[needed..].iter().all(|byte| *byte == 0xa5));
    }
}

#[test]
fn fixtures_ordinal_number_match_exports_and_rust_bits() {
    for fields in fixture_rows("ordinal_number") {
        let args: Vec<_> = fields[1].split(';').collect();
        let value: u128 = args[0].parse().unwrap();
        let mut rust = [0; 1024];
        let expected = ricemath_numconv::write_ordinal_number(value, &mut rust).unwrap();
        let mut actual = [0xa5; 1024];
        let mut needed = usize::MAX;
        // SAFETY: output pointers name distinct live objects with sufficient storage.
        let status = unsafe {
            rm_numconv_write_ordinal_number(
                RmU128 {
                    high: u64::try_from(value >> 64).unwrap(),
                    low: u64::try_from(value & u128::from(u64::MAX)).unwrap(),
                },
                actual.as_mut_ptr(),
                actual.len(),
                &raw mut needed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(&actual[..needed], expected.as_bytes());
        assert_eq!(&actual[..needed], fields[3].as_bytes());
        assert!(actual[needed..].iter().all(|byte| *byte == 0xa5));
    }
}

#[test]
fn fixtures_radix_match_exports_and_rust_bits() {
    for fields in fixture_rows("radix") {
        let args: Vec<_> = fields[1].split(';').collect();
        let value: i128 = args[0].parse().unwrap();
        let mut rust = [0; 1024];
        let expected =
            ricemath_numconv::write_radix(value, args[1].parse().unwrap(), &mut rust).unwrap();
        let mut actual = [0xa5; 1024];
        let mut needed = usize::MAX;
        // SAFETY: output pointers name distinct live objects with sufficient storage.
        let status = unsafe {
            rm_numconv_write_radix(
                value.into(),
                args[1].parse().unwrap(),
                actual.as_mut_ptr(),
                actual.len(),
                &raw mut needed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(&actual[..needed], expected.as_bytes());
        assert_eq!(&actual[..needed], fields[3].as_bytes());
        assert!(actual[needed..].iter().all(|byte| *byte == 0xa5));
        let mut parsed = RmI128 { high: 12, low: 34 };
        // SAFETY: input is readable and parsed is a distinct writable object.
        let status = unsafe {
            rm_numconv_parse_radix(
                expected.as_ptr(),
                expected.len(),
                args[1].parse().unwrap(),
                &raw mut parsed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(parsed, RmI128::from(value));
    }
}

#[test]
fn fixtures_negative_radix_match_exports_and_rust_bits() {
    for fields in fixture_rows("negative_radix") {
        let args: Vec<_> = fields[1].split(';').collect();
        let value: i128 = args[0].parse().unwrap();
        let mut rust = [0; 1024];
        let expected =
            ricemath_numconv::write_negative_radix(value, args[1].parse().unwrap(), &mut rust)
                .unwrap();
        let mut actual = [0xa5; 1024];
        let mut needed = usize::MAX;
        // SAFETY: output pointers name distinct live objects with sufficient storage.
        let status = unsafe {
            rm_numconv_write_negative_radix(
                value.into(),
                args[1].parse().unwrap(),
                actual.as_mut_ptr(),
                actual.len(),
                &raw mut needed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(&actual[..needed], expected.as_bytes());
        assert_eq!(&actual[..needed], fields[3].as_bytes());
        assert!(actual[needed..].iter().all(|byte| *byte == 0xa5));
        let mut parsed = RmI128 { high: 12, low: 34 };
        // SAFETY: input is readable and parsed is a distinct writable object.
        let status = unsafe {
            rm_numconv_parse_negative_radix(
                expected.as_ptr(),
                expected.len(),
                args[1].parse().unwrap(),
                &raw mut parsed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(parsed, RmI128::from(value));
    }
}

#[test]
fn fixtures_balanced_ternary_match_exports_and_rust_bits() {
    for fields in fixture_rows("balanced_ternary") {
        let args: Vec<_> = fields[1].split(';').collect();
        let value: i128 = args[0].parse().unwrap();
        let mut rust = [0; 1024];
        let expected = ricemath_numconv::write_balanced_ternary(value, &mut rust).unwrap();
        let mut actual = [0xa5; 1024];
        let mut needed = usize::MAX;
        // SAFETY: output pointers name distinct live objects with sufficient storage.
        let status = unsafe {
            rm_numconv_write_balanced_ternary(
                value.into(),
                actual.as_mut_ptr(),
                actual.len(),
                &raw mut needed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(&actual[..needed], expected.as_bytes());
        assert_eq!(&actual[..needed], fields[3].as_bytes());
        assert!(actual[needed..].iter().all(|byte| *byte == 0xa5));
        let mut parsed = RmI128 { high: 12, low: 34 };
        // SAFETY: input is readable and parsed is a distinct writable object.
        let status = unsafe {
            rm_numconv_parse_balanced_ternary(
                expected.as_ptr(),
                expected.len(),
                &raw mut parsed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(parsed, RmI128::from(value));
    }
}

#[test]
fn fixtures_roman_match_exports_and_rust_bits() {
    for fields in fixture_rows("roman") {
        let args: Vec<_> = fields[1].split(';').collect();
        let value: u16 = args[0].parse().unwrap();
        let mut expected = String::new();
        ricemath_numconv::roman::write_roman(value, &mut expected).unwrap();
        let mut actual = [0xa5; 1024];
        let mut needed = usize::MAX;
        // SAFETY: output pointers name distinct live objects with sufficient storage.
        let status = unsafe {
            rm_numconv_write_roman(
                value,
                actual.as_mut_ptr(),
                actual.len(),
                &raw mut needed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(&actual[..needed], expected.as_bytes());
        assert_eq!(&actual[..needed], fields[3].as_bytes());
        assert!(actual[needed..].iter().all(|byte| *byte == 0xa5));
        let mut parsed = 0;
        // SAFETY: input is readable and parsed is a distinct writable object.
        let status = unsafe {
            rm_numconv_parse_roman(
                expected.as_ptr(),
                expected.len(),
                &raw mut parsed,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 0);
        assert_eq!(parsed, value);
    }
}

#[test]
fn fixtures_parse_roman_errors_preserve_output() {
    for fields in fixture_rows("parse_roman") {
        let mut result = 42;
        assert_eq!(fields[2], "invalid");
        // SAFETY: input and output are valid distinct live objects.
        let status = unsafe {
            rm_numconv_parse_roman(
                fields[1].as_ptr(),
                fields[1].len(),
                &raw mut result,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 1);
        assert_eq!(result, 42);
    }
}

#[test]
fn fixtures_parse_cardinal_errors_preserve_output() {
    for fields in fixture_rows("parse_cardinal") {
        let mut result = RmI128 { high: 12, low: 34 };
        assert_eq!(fields[2], "invalid");
        // SAFETY: input and output are valid distinct live objects.
        let status = unsafe {
            rm_numconv_parse_cardinal(
                fields[1].as_ptr(),
                fields[1].len(),
                &raw mut result,
                core::ptr::null_mut(),
            )
        };
        assert_eq!(status, 1);
        assert_eq!(result, RmI128 { high: 12, low: 34 });
    }
}

#[test]
fn four_threads_have_no_shared_state() {
    std::thread::scope(|scope| {
        for _ in 0..4 {
            scope.spawn(|| {
                fixtures_cardinal_match_exports_and_rust_bits();
                fixtures_ordinal_match_exports_and_rust_bits();
                fixtures_ordinal_number_match_exports_and_rust_bits();
                fixtures_radix_match_exports_and_rust_bits();
                fixtures_negative_radix_match_exports_and_rust_bits();
                fixtures_balanced_ternary_match_exports_and_rust_bits();
                fixtures_roman_match_exports_and_rust_bits();
            });
        }
    });
}
