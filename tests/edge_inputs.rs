//! Edge inputs: NaN, infinity, -0.0, the smallest and the largest numbers in each argument of each plain function,
//! and wrong lengths. The result is an error or a value without NaN, never a panic.

use core::fmt::Debug;
use core::panic::AssertUnwindSafe;
use ricemath_numconv::roman::{parse_roman, write_roman};
use ricemath_numconv::*;
use std::panic::catch_unwind;

const SPECIAL: [f64; 12] = [
    f64::NAN,
    f64::INFINITY,
    f64::NEG_INFINITY,
    0.0,
    -0.0,
    5.0e-324,
    -5.0e-324,
    f64::MIN_POSITIVE,
    f64::MAX,
    f64::MIN,
    1.0,
    -1.0,
];

const SIGNED: [i128; 7] = [0, -1, 1, i128::MIN, i128::MAX, i128::MIN + 1, i128::MAX - 1];
const UNSIGNED: [u128; 5] = [0, 1, 2, u128::MAX, u128::MAX - 1];
const SMALL: [u64; 5] = [0, 1, 2, u64::MAX, u64::MAX - 1];
const BASES: [u32; 7] = [0, 1, 2, 36, 37, u32::MAX, 10];
const DIGITS: [u32; 5] = [0, 1, 38, 39, u32::MAX];
const TEXTS: [&str; 14] = [
    "",
    " ",
    "-",
    "+",
    "/",
    "0/0",
    "1/0",
    "-0",
    ".",
    "e",
    "1e999999999999",
    "99999999999999999999999999999999999999999999",
    "-170141183460469231731687303715884105728",
    "ÿ\u{0}\u{10FFFF}",
];
const LENGTHS: [usize; 5] = [0, 1, 2, 3, 200];

/// Runs the call; a panic gives the name of the function.
fn run<R: Debug, E: Debug>(name: &str, a: &[f64], call: impl FnOnce() -> Result<R, E>) {
    let result = catch_unwind(AssertUnwindSafe(call));
    let result = result.unwrap_or_else(|_| panic!("panic in {name}{a:?}"));
    if let Ok(value) = result {
        assert!(
            !a.iter().any(|x| x.is_nan()),
            "{name}{a:?}: NaN was accepted"
        );
        let text = format!("{value:?}");
        assert!(!text.contains("NaN"), "{name}{a:?} gave {text}");
    }
}

/// Puts each special value in each argument, alone and in two arguments at the same time.
fn sweep<const N: usize, R: Debug, E: Debug>(
    name: &str,
    good: [f64; N],
    call: impl Fn([f64; N]) -> Result<R, E>,
) {
    assert!(call(good).is_ok(), "{name}: the good input fails");
    for i in 0..N {
        for j in i..N {
            for x in SPECIAL {
                for y in SPECIAL {
                    let mut a = good;
                    a[j] = y;
                    a[i] = x;
                    run(name, &a, || call(a));
                }
            }
        }
    }
}

macro_rules! sweeps {
    ($($name:ident($($a:ident = $good:expr),+) => $call:expr;)+) => {
        $(sweep(stringify!($name), [$($good),+], |[$($a),+]| $call);)+
    };
}

/// The call with a buffer of each length in `LENGTHS`.
fn lengths<R: Debug>(name: &str, call: impl Fn(&mut [u8]) -> Result<R, Error>) {
    for n in LENGTHS {
        let mut out = vec![0_u8; n];
        run(name, &[], || call(&mut out));
    }
}

fn denominators(x: f64, call: impl Fn(f64, u64) -> Result<String, Error>, name: &str) {
    for d in SMALL {
        run(name, &[x], || call(x, d));
    }
}

#[test]
fn float_arguments() {
    sweeps! {
        // name(argument = good value, ...) => call;
        float_to_fraction_exact(x = 0.75) => float_to_fraction_exact(x);
        best_fraction(x = 0.75, d = 16.0) => best_fraction(x, if d.is_finite() && d >= 0.0 { d as u64 } else { 0 });
        nearest_fraction_of(x = 5.3, d = 16.0) => nearest_fraction_of(x, if d.is_finite() && d >= 0.0 { d as u64 } else { 0 });
        nearest_fraction_error(x = 5.3, d = 16.0) => nearest_fraction_error(x, if d.is_finite() && d >= 0.0 { d as u64 } else { 0 });
        write_feet_inches(x = 75.4, d = 16.0) => {
            let mut out = [0_u8; 80];
            write_feet_inches(x, if d.is_finite() && d >= 0.0 { d as u64 } else { 0 }, &mut out).map(str::to_string)
        };
    }
    for x in SPECIAL {
        denominators(
            x,
            |x, d| best_fraction(x, d).map(|f| format!("{f:?}")),
            "best_fraction",
        );
        denominators(
            x,
            |x, d| nearest_fraction_of(x, d).map(|f| format!("{f:?}")),
            "nearest_fraction_of",
        );
        denominators(
            x,
            |x, d| nearest_fraction_error(x, d).map(|f| format!("{f:?}")),
            "nearest_fraction_error",
        );
        denominators(
            x,
            |x, d| write_feet_inches(x, d, &mut [0_u8; 80]).map(str::to_string),
            "write_feet_inches",
        );
    }
}

#[test]
fn integer_arguments() {
    for n in SIGNED {
        for d in UNSIGNED {
            for m in SMALL {
                run("best_fraction_exact", &[], || best_fraction_exact(n, d, m));
            }
            run("write_mixed", &[], || {
                write_mixed(n, d, &mut [0_u8; 200]).map(str::to_string)
            });
            run("write_fraction", &[], || {
                write_fraction(n, d, &mut [0_u8; 200]).map(str::to_string)
            });
            for digits in DIGITS {
                for rounding in [Rounding::HalfEven, Rounding::HalfUp, Rounding::TowardZero] {
                    run("fraction_to_decimal_text", &[], || {
                        let mut out = [0_u8; 200];
                        fraction_to_decimal_text(n, d, digits, rounding, &mut out)
                            .map(|(t, b)| (t.to_string(), b))
                    });
                }
            }
        }
        run("write_cardinal", &[], || {
            write_cardinal(n, &mut [0_u8; 400]).map(str::to_string)
        });
        for base in BASES {
            run("write_radix", &[], || {
                write_radix(n, base, &mut [0_u8; 200]).map(str::to_string)
            });
            run("write_negative_radix", &[], || {
                write_negative_radix(n, base, &mut [0_u8; 200]).map(str::to_string)
            });
        }
        run("write_balanced_ternary", &[], || {
            write_balanced_ternary(n, &mut [0_u8; 200]).map(str::to_string)
        });
    }
    for d in UNSIGNED {
        run("is_terminating_decimal", &[], || {
            Ok::<_, Error>(is_terminating_decimal(d))
        });
        run("decimal_digits_needed", &[], || decimal_digits_needed(d));
        run("write_ordinal", &[], || {
            write_ordinal(d, &mut [0_u8; 400]).map(str::to_string)
        });
        run("write_ordinal_number", &[], || {
            write_ordinal_number(d, &mut [0_u8; 400]).map(str::to_string)
        });
    }
    for v in [0_u16, 1, 3999, 4000, u16::MAX] {
        run("write_roman", &[], || {
            let mut out = String::new();
            write_roman(v, &mut out).map(|()| out)
        });
    }
}

#[test]
fn text_arguments() {
    for t in TEXTS {
        run("parse_roman", &[], || parse_roman(t));
        run("parse_cardinal", &[], || parse_cardinal(t));
        run("parse_balanced_ternary", &[], || parse_balanced_ternary(t));
        run("parse_fraction", &[], || parse_fraction(t));
        run("decimal_text_to_fraction", &[], || {
            decimal_text_to_fraction(t)
        });
        for base in BASES {
            run("parse_radix", &[], || parse_radix(t, base));
            run("parse_negative_radix", &[], || {
                parse_negative_radix(t, base)
            });
        }
        for m in SMALL {
            run("best_fraction_text", &[], || best_fraction_text(t, m));
        }
    }
}

#[test]
fn empty_lists_and_wrong_lengths() {
    lengths("write_cardinal", |o| {
        write_cardinal(i128::MIN, o).map(str::to_string)
    });
    lengths("write_ordinal", |o| {
        write_ordinal(u128::MAX, o).map(str::to_string)
    });
    lengths("write_ordinal_number", |o| {
        write_ordinal_number(u128::MAX, o).map(str::to_string)
    });
    lengths("write_radix", |o| {
        write_radix(i128::MIN, 2, o).map(str::to_string)
    });
    lengths("write_negative_radix", |o| {
        write_negative_radix(i128::MIN, 2, o).map(str::to_string)
    });
    lengths("write_balanced_ternary", |o| {
        write_balanced_ternary(i128::MIN, o).map(str::to_string)
    });
    lengths("write_mixed", |o| {
        write_mixed(-355, 113, o).map(str::to_string)
    });
    lengths("write_fraction", |o| {
        write_fraction(-355, 113, o).map(str::to_string)
    });
    lengths("write_feet_inches", |o| {
        write_feet_inches(75.4375, 16, o).map(str::to_string)
    });
    lengths("fraction_to_decimal_text", |o| {
        fraction_to_decimal_text(-355, 113, 30, Rounding::HalfUp, o)
            .map(|(t, b)| (t.to_string(), b))
    });
}

#[test]
fn a_panic_is_named() {
    let caught = catch_unwind(|| run("f", &[1.0], || -> Result<(), ()> { panic!("x") }));
    assert!(caught.is_err());
}
