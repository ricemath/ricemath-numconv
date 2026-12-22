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

#[test]
fn fixtures_match_exports_and_rust_bits() {
    for line in include_str!("../../tests/fixtures/values.tsv")
        .lines()
        .skip(2)
    {
        let fields: Vec<_> = line.split('\t').collect();
        let args: Vec<_> = fields[1].split(';').collect();
        let mut actual = [0xa5; 1024];
        let mut rust = [0; 1024];
        let mut needed = usize::MAX;
        let mut parsed = RmI128 { high: 12, low: 34 };
        let mut roman = 0;
        let detail = core::ptr::null_mut();
        // SAFETY: all pointers refer to live, disjoint buffers and objects.
        let (status, expected) = unsafe {
            match fields[0] {
                "cardinal" => {
                    let value: i128 = args[0].parse().unwrap();
                    let expected = ricemath_numconv::write_cardinal(value, &mut rust)
                        .unwrap()
                        .as_bytes()
                        .to_vec();
                    let status = rm_numconv_write_cardinal(
                        value.into(),
                        actual.as_mut_ptr(),
                        actual.len(),
                        &raw mut needed,
                        detail,
                    );
                    assert_eq!(
                        rm_numconv_parse_cardinal(
                            expected.as_ptr(),
                            expected.len(),
                            &raw mut parsed,
                            detail
                        ),
                        0
                    );
                    assert_eq!(parsed, RmI128::from(value));
                    (status, expected)
                }
                "ordinal" => {
                    let value: u128 = args[0].parse().unwrap();
                    let expected = ricemath_numconv::write_ordinal(value, &mut rust)
                        .unwrap()
                        .as_bytes()
                        .to_vec();
                    let status = rm_numconv_write_ordinal(
                        RmU128 {
                            high: u64::try_from(value >> 64).unwrap(),
                            low: u64::try_from(value & u128::from(u64::MAX)).unwrap(),
                        },
                        actual.as_mut_ptr(),
                        actual.len(),
                        &raw mut needed,
                        detail,
                    );
                    (status, expected)
                }
                "ordinal_number" => {
                    let value: u128 = args[0].parse().unwrap();
                    let expected = ricemath_numconv::write_ordinal_number(value, &mut rust)
                        .unwrap()
                        .as_bytes()
                        .to_vec();
                    let status = rm_numconv_write_ordinal_number(
                        RmU128 {
                            high: u64::try_from(value >> 64).unwrap(),
                            low: u64::try_from(value & u128::from(u64::MAX)).unwrap(),
                        },
                        actual.as_mut_ptr(),
                        actual.len(),
                        &raw mut needed,
                        detail,
                    );
                    (status, expected)
                }
                "radix" => {
                    let value: i128 = args[0].parse().unwrap();
                    let expected =
                        ricemath_numconv::write_radix(value, args[1].parse().unwrap(), &mut rust)
                            .unwrap()
                            .as_bytes()
                            .to_vec();
                    let status = rm_numconv_write_radix(
                        value.into(),
                        args[1].parse().unwrap(),
                        actual.as_mut_ptr(),
                        actual.len(),
                        &raw mut needed,
                        detail,
                    );
                    assert_eq!(
                        rm_numconv_parse_radix(
                            expected.as_ptr(),
                            expected.len(),
                            args[1].parse().unwrap(),
                            &raw mut parsed,
                            detail
                        ),
                        0
                    );
                    assert_eq!(parsed, RmI128::from(value));
                    (status, expected)
                }
                "negative_radix" => {
                    let value: i128 = args[0].parse().unwrap();
                    let expected = ricemath_numconv::write_negative_radix(
                        value,
                        args[1].parse().unwrap(),
                        &mut rust,
                    )
                    .unwrap()
                    .as_bytes()
                    .to_vec();
                    let status = rm_numconv_write_negative_radix(
                        value.into(),
                        args[1].parse().unwrap(),
                        actual.as_mut_ptr(),
                        actual.len(),
                        &raw mut needed,
                        detail,
                    );
                    assert_eq!(
                        rm_numconv_parse_negative_radix(
                            expected.as_ptr(),
                            expected.len(),
                            args[1].parse().unwrap(),
                            &raw mut parsed,
                            detail
                        ),
                        0
                    );
                    assert_eq!(parsed, RmI128::from(value));
                    (status, expected)
                }
                "balanced_ternary" => {
                    let value: i128 = args[0].parse().unwrap();
                    let expected = ricemath_numconv::write_balanced_ternary(value, &mut rust)
                        .unwrap()
                        .as_bytes()
                        .to_vec();
                    let status = rm_numconv_write_balanced_ternary(
                        value.into(),
                        actual.as_mut_ptr(),
                        actual.len(),
                        &raw mut needed,
                        detail,
                    );
                    assert_eq!(
                        rm_numconv_parse_balanced_ternary(
                            expected.as_ptr(),
                            expected.len(),
                            &raw mut parsed,
                            detail
                        ),
                        0
                    );
                    assert_eq!(parsed, RmI128::from(value));
                    (status, expected)
                }
                "roman" => {
                    let value: u16 = args[0].parse().unwrap();
                    let mut text = String::new();
                    ricemath_numconv::roman::write_roman(value, &mut text).unwrap();
                    let expected = text.into_bytes();
                    let status = rm_numconv_write_roman(
                        value,
                        actual.as_mut_ptr(),
                        actual.len(),
                        &raw mut needed,
                        detail,
                    );
                    assert_eq!(
                        rm_numconv_parse_roman(
                            expected.as_ptr(),
                            expected.len(),
                            &raw mut roman,
                            detail
                        ),
                        0
                    );
                    assert_eq!(roman, value);
                    (status, expected)
                }
                "parse_roman" => {
                    let mut result = 42;
                    assert_eq!(rm_numconv_parse_roman(args[0].as_ptr(), args[0].len(), &raw mut result, detail), 1);
                    assert_eq!(result, 42);
                    continue;
                }
                "parse_cardinal" => {
                    assert_eq!(fields[2], "invalid");
                    assert_eq!(
                        rm_numconv_parse_cardinal(
                            args[0].as_ptr(),
                            args[0].len(),
                            &raw mut parsed,
                            detail
                        ),
                        1
                    );
                    assert_eq!(parsed, RmI128 { high: 12, low: 34 });
                    continue;
                }
                other => panic!("unhandled fixture function: {other}"),
            }
        };
        assert_eq!(status, 0);
        assert_eq!(&actual[..needed], expected);
        assert_eq!(&actual[..needed], fields[3].as_bytes());
        assert!(actual[needed..].iter().all(|byte| *byte == 0xa5));
    }
}

#[test]
fn four_threads_have_no_shared_state() {
    std::thread::scope(|scope| {
        for _ in 0..4 {
            scope.spawn(fixtures_match_exports_and_rust_bits);
        }
    });
}
