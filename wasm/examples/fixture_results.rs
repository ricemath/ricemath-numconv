//! Prints the result of the Rust core for every row of `tests/fixtures/values.tsv`.
//!
//! Run from the repository root:
//! `cargo run --offline --locked --quiet -p ricemath-numconv-wasm --example fixture_results`
//!
//! The program uses no random number, no time and no path. Each line has fields separated by tabs:
//!
//! 1. `R`
//! 2. the type: `f64`, `f32`, or `text` for a function with text or integers only
//! 3. the function number: the position of the function name in the sorted list of the
//!    function names of the fixture file, from 0
//! 4. `name:case`, the function name and the fixture case (the line number of the fixture row,
//!    from 1, when the row has no case name)
//! 5. the arguments, a list separated by commas
//! 6. the results, a list separated by commas
//! 7. the C status number: 0 success, 1 invalid, 2 length, 3 overflow, 4 null, 5 internal
//! 8. the detail field: the name of the argument (or of the function for an overflow) that the C
//!    function sets in its detail object, or `-`
//!
//! A floating-point number is its bits as 16 (`f64`) or 8 (`f32`) hexadecimal digits. An integer
//! is `i` and its decimal digits. A text is `t` and its UTF-8 bytes as hexadecimal digits. A
//! complex number is two numbers. A slice argument is `n`, its length, then its elements. An
//! empty list is `-`. The last line is `END <number of R lines>`.
//!
//! The program compares each result with the fixture value (all rows here are exact) and ends
//! with a failure status when one differs.

use core::fmt::Write as _;
use ricemath_numconv::roman::{parse_roman, write_roman};
use ricemath_numconv::{
    Error, parse_balanced_ternary, parse_cardinal, parse_negative_radix, parse_radix,
    write_balanced_ternary, write_cardinal, write_negative_radix, write_ordinal,
    write_ordinal_number, write_radix,
};
use std::io::Write as _;
use std::process::ExitCode;

/// The fixture file.
const FIXTURES: &str = include_str!("../../tests/fixtures/values.tsv");

/// Fixture rows that no public Rust function can run: the exact name `function:case`, and the
/// reason. The list is empty: every row has a public function.
pub(crate) const EXCEPTIONS: &[(&str, &str)] = &[];

/// The size of the output buffers.
const BUFFER: usize = 1024;

/// The result of one call.
struct Outcome {
    /// The result list.
    results: String,
    /// The C status.
    status: i32,
    /// The detail field.
    detail: &'static str,
}

/// The C status and the detail field of an error.
fn status_of(error: Error) -> (i32, &'static str) {
    match error {
        Error::InvalidInput { name, .. } => (1, name),
        Error::Length { name, .. } => (2, name),
        Error::Overflow { function } => (3, function),
        _ => (5, "internal"),
    }
}

/// The text form of a byte string.
fn text(bytes: &[u8]) -> String {
    let mut out = String::from("t");
    for byte in bytes {
        // A write to a `String` cannot fail.
        let _ = write!(out, "{byte:02x}");
    }
    out
}

/// The outcome of a call that gives a text.
fn text_outcome(result: Result<&str, Error>) -> Outcome {
    match result {
        Ok(value) => Outcome {
            results: text(value.as_bytes()),
            status: 0,
            detail: "-",
        },
        Err(error) => failure(error),
    }
}

/// The outcome of a call that gives an integer.
fn int_outcome<T: core::fmt::Display>(result: Result<T, Error>) -> Outcome {
    match result {
        Ok(value) => Outcome {
            results: format!("i{value}"),
            status: 0,
            detail: "-",
        },
        Err(error) => failure(error),
    }
}

/// The outcome of an error.
fn failure(error: Error) -> Outcome {
    let (status, detail) = status_of(error);
    Outcome {
        results: String::from("-"),
        status,
        detail,
    }
}

/// An integer argument of the type `T`, with its canonical `i` form.
fn int<T: core::str::FromStr + core::fmt::Display>(
    arg: Option<&&str>,
) -> Result<(T, String), String> {
    let arg = arg.ok_or("missing argument")?;
    let value: T = arg.parse().map_err(|_| format!("bad integer {arg:?}"))?;
    let shown = format!("i{value}");
    Ok((value, shown))
}

/// Runs one row. The result is the argument list and the outcome.
fn run_row(function: &str, args: &[&str]) -> Result<(String, Outcome), String> {
    let mut out = [0_u8; BUFFER];
    let first = args.first();
    let (list, outcome) = match function {
        "roman" => {
            let (value, shown) = int::<u16>(first)?;
            let mut s = String::new();
            let result = write_roman(value, &mut s);
            let outcome = match result {
                Ok(()) => text_outcome(Ok(s.as_str())),
                Err(error) => failure(error),
            };
            (shown, outcome)
        }
        "cardinal" => {
            let (value, shown) = int::<i128>(first)?;
            (shown, text_outcome(write_cardinal(value, &mut out)))
        }
        "ordinal" => {
            let (value, shown) = int::<u128>(first)?;
            (shown, text_outcome(write_ordinal(value, &mut out)))
        }
        "ordinal_number" => {
            let (value, shown) = int::<u128>(first)?;
            (shown, text_outcome(write_ordinal_number(value, &mut out)))
        }
        "balanced_ternary" => {
            let (value, shown) = int::<i128>(first)?;
            (shown, text_outcome(write_balanced_ternary(value, &mut out)))
        }
        "radix" | "negative_radix" => {
            let (value, shown) = int::<i128>(first)?;
            let (base, base_shown) = int::<u32>(args.get(1))?;
            let result = if function == "radix" {
                write_radix(value, base, &mut out)
            } else {
                write_negative_radix(value, base, &mut out)
            };
            (format!("{shown},{base_shown}"), text_outcome(result))
        }
        "parse_roman" => {
            let arg = first.ok_or("missing argument")?;
            (text(arg.as_bytes()), int_outcome(parse_roman(arg)))
        }
        "parse_cardinal" => {
            let arg = first.ok_or("missing argument")?;
            (text(arg.as_bytes()), int_outcome(parse_cardinal(arg)))
        }
        "parse_radix" | "parse_negative_radix" => {
            let arg = first.ok_or("missing argument")?;
            let (base, base_shown) = int::<u32>(args.get(1))?;
            let result = if function == "parse_radix" {
                parse_radix(arg, base)
            } else {
                parse_negative_radix(arg, base)
            };
            (
                format!("{},{base_shown}", text(arg.as_bytes())),
                int_outcome(result),
            )
        }
        "parse_balanced_ternary" => {
            let arg = first.ok_or("missing argument")?;
            (
                text(arg.as_bytes()),
                int_outcome(parse_balanced_ternary(arg)),
            )
        }
        _ => return Err(format!("no public function for {function}")),
    };
    Ok((list, outcome))
}

/// The status of an error kind of the fixture file.
fn status_of_kind(kind: &str) -> Option<i32> {
    match kind {
        "invalid" => Some(1),
        "length" => Some(2),
        "overflow" => Some(3),
        _ => None,
    }
}

/// The expected results of a row: the fixture value in the output form.
fn expected(function: &str, value: &str) -> Result<String, String> {
    if function.starts_with("parse_") {
        let number: i128 = value.parse().map_err(|_| format!("bad value {value:?}"))?;
        Ok(format!("i{number}"))
    } else {
        Ok(text(value.as_bytes()))
    }
}

/// The lines of the output, and the rows that disagree with the fixtures.
pub(crate) fn render() -> (String, Vec<String>) {
    let rows: Vec<(usize, Vec<&str>)> = FIXTURES
        .lines()
        .enumerate()
        .skip(2)
        .map(|(index, line)| (index + 1, line.split('\t').collect()))
        .collect();
    let mut names: Vec<&str> = rows
        .iter()
        .filter_map(|(_, c)| c.first().copied())
        .collect();
    names.sort_unstable();
    names.dedup();
    let mut body = String::new();
    let mut problems = Vec::new();
    let mut count = 0_usize;
    for (line, columns) in &rows {
        let [function, args, error, value, _scale] = columns.as_slice() else {
            problems.push(format!("line {line}: not five fields"));
            continue;
        };
        let name = format!("{function}:{line}");
        if EXCEPTIONS.iter().any(|(listed, _)| *listed == name) {
            continue;
        }
        let number = names
            .iter()
            .position(|n| n == function)
            .unwrap_or(usize::MAX);
        let arg_list: Vec<&str> = args.split(';').collect();
        match run_row(function, &arg_list) {
            Err(message) => problems.push(format!("{name}: {message}")),
            Ok((shown, outcome)) => {
                let agrees = match status_of_kind(error) {
                    Some(status) => outcome.status == status && outcome.results == "-",
                    None => {
                        error.is_empty()
                            && outcome.status == 0
                            && expected(function, value).is_ok_and(|e| e == outcome.results)
                    }
                };
                if !agrees {
                    problems.push(format!("{name}: result differs from the fixture"));
                }
                let _ = writeln!(
                    body,
                    "R\ttext\t{number}\t{name}\t{shown}\t{}\t{}\t{}",
                    outcome.results, outcome.status, outcome.detail
                );
                count += 1;
            }
        }
    }
    let _ = writeln!(body, "END {count}");
    (body, problems)
}

/// Prints the results and returns the exit status.
pub(crate) fn main() -> ExitCode {
    let (body, problems) = render();
    let mut stdout = std::io::stdout().lock();
    if stdout.write_all(body.as_bytes()).is_err() {
        return ExitCode::FAILURE;
    }
    if problems.is_empty() {
        return ExitCode::SUCCESS;
    }
    let mut stderr = std::io::stderr().lock();
    for problem in &problems {
        let _ = writeln!(stderr, "{problem}");
    }
    ExitCode::FAILURE
}
