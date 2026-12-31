//! Replays the fixture rows against the crate and writes the validation report as JSON.
//!
//! Usage: `cargo run --example validation_report [path]`. Without a path the report goes to
//! standard output. Every function of this crate gives an exact result (text or an integer),
//! so each record has type `exact`, worst 0, and one difference ends the program with an error.

use std::io::Write;

use ricemath_numconv::roman::{parse_roman, write_roman};
use ricemath_numconv::{
    Error, parse_balanced_ternary, parse_cardinal, parse_negative_radix, parse_radix,
    write_balanced_ternary, write_cardinal, write_negative_radix, write_ordinal,
    write_ordinal_number, write_radix,
};

/// The fixture fields used by the report.
struct Row<'a> {
    args: Vec<&'a str>,
    error: &'a str,
    value: &'a str,
}

/// Read all five fields without indexing or unchecked conversions.
fn parse_row(line: &str) -> Result<(&str, Row<'_>), String> {
    let mut fields = line.split('\t');
    let function = fields.next().ok_or("no function")?;
    let args = fields.next().ok_or("no arguments")?;
    let error = fields.next().ok_or("no error field")?;
    let value = fields.next().ok_or("no value field")?;
    let scale = fields.next().ok_or("no scale field")?;
    if fields.next().is_some()
        || function.is_empty()
        || (!error.is_empty() && !value.is_empty())
        || scale.contains(';')
    {
        return Err("invalid fixture row".to_owned());
    }
    Ok((
        function,
        Row {
            args: args.split(';').collect(),
            error,
            value,
        },
    ))
}

/// Read the requested function and report malformed or missing rows.
fn rows(function: &str) -> Result<Vec<Row<'static>>, String> {
    let mut found = Vec::new();
    for line in include_str!("../tests/fixtures/values.tsv").lines().skip(2) {
        let (name, row) = parse_row(line)?;
        if name == function {
            found.push(row);
        }
    }
    if found.is_empty() {
        return Err(format!("no fixture rows for {function}"));
    }
    Ok(found)
}

/// The fixture functions of the report, in the order of the report.
const FUNCTIONS: [&str; 9] = [
    "balanced_ternary",
    "cardinal",
    "negative_radix",
    "ordinal",
    "ordinal_number",
    "parse_cardinal",
    "parse_roman",
    "radix",
    "roman",
];

/// Gives the error kind name of a failed call, or an empty text.
fn kind(result: &Result<(), Error>) -> &'static str {
    match result {
        Ok(()) => "",
        Err(Error::InvalidInput { .. }) => "invalid",
        Err(_) => "other",
    }
}

/// Checks one row, and gives the reason of a difference.
fn check(function: &str, row: &Row<'_>) -> Result<(), String> {
    let mut buf = [0_u8; 1024];
    let arg0 = row.args.first().copied().ok_or("no argument")?;
    let big = |t: &str| t.parse::<i128>().map_err(|e| e.to_string());
    let ubig = |t: &str| t.parse::<u128>().map_err(|e| e.to_string());
    let text_is = |got: Result<&str, Error>| match got {
        Ok(text) if text == row.value => Ok(()),
        other => Err(format!("{other:?}")),
    };
    let int_is = |got: Result<i128, Error>, want: i128| match got {
        Ok(v) if v == want => Ok(()),
        other => Err(format!("{other:?}")),
    };
    match function {
        "radix" | "negative_radix" => {
            let value = big(arg0)?;
            let base: u32 = row
                .args
                .get(1)
                .ok_or("no base")?
                .parse()
                .map_err(|_| "base".to_owned())?;
            if function == "radix" {
                text_is(write_radix(value, base, &mut buf))?;
                int_is(parse_radix(row.value, base), value)
            } else {
                text_is(write_negative_radix(value, base, &mut buf))?;
                int_is(parse_negative_radix(row.value, base), value)
            }
        }
        "balanced_ternary" => {
            let value = big(arg0)?;
            text_is(write_balanced_ternary(value, &mut buf))?;
            int_is(parse_balanced_ternary(row.value), value)
        }
        "cardinal" => {
            let value = big(arg0)?;
            text_is(write_cardinal(value, &mut buf))?;
            int_is(parse_cardinal(row.value), value)
        }
        "ordinal" => text_is(write_ordinal(ubig(arg0)?, &mut buf)),
        "ordinal_number" => text_is(write_ordinal_number(ubig(arg0)?, &mut buf)),
        "parse_cardinal" => match kind(&parse_cardinal(arg0).map(drop)) {
            k if k == row.error => Ok(()),
            k => Err(format!("error kind {k:?}")),
        },
        "parse_roman" => match kind(&parse_roman(arg0).map(drop)) {
            k if k == row.error => Ok(()),
            k => Err(format!("error kind {k:?}")),
        },
        "roman" => {
            let value: u16 = arg0.parse().map_err(|_| "value".to_owned())?;
            let mut out = String::new();
            write_roman(value, &mut out).map_err(|e| format!("{e:?}"))?;
            if out != row.value {
                return Err(format!("{out:?}"));
            }
            match parse_roman(row.value) {
                Ok(v) if v == value => Ok(()),
                other => Err(format!("{other:?}")),
            }
        }
        _ => Err("unknown function".to_owned()),
    }
}

fn main() -> Result<(), String> {
    let mut records = Vec::new();
    for function in FUNCTIONS {
        let rows = rows(function)?;
        for row in &rows {
            check(function, row).map_err(|why| format!("{function} {:?}: {why}", row.args))?;
        }
        records.push(format!(
            "{{\"name\":\"{function}\",\"type\":\"exact\",\"rows\":{},\"error_rows\":{},\"worst\":0}}",
            rows.len(),
            rows.iter().filter(|r| !r.error.is_empty()).count()
        ));
    }
    let report = format!("[\n{}\n]\n", records.join(",\n"));
    match std::env::args().nth(1) {
        Some(path) => std::fs::write(path, report).map_err(|e| e.to_string()),
        None => std::io::stdout()
            .write_all(report.as_bytes())
            .map_err(|e| e.to_string()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fixture_reader_checks_every_report_row() -> Result<(), String> {
        for function in FUNCTIONS {
            let rows = rows(function)?;
            assert!(!rows.is_empty());
            for row in rows {
                check(function, &row)?;
            }
        }
        Ok(())
    }

    #[test]
    fn fixture_reader_rejects_missing_rows() {
        assert!(rows("no such function").is_err());
    }

    #[test]
    fn fixture_reader_keeps_empty_input_arguments() -> Result<(), String> {
        let (_, row) = parse_row("fn\t\tinvalid\t\t")?;
        assert_eq!(row.args, [""]);
        assert_eq!(row.error, "invalid");
        Ok(())
    }

    #[test]
    fn fixture_reader_rejects_malformed_rows() {
        for line in [
            "",
            "fn\targ",
            "fn\targ\t\tvalue",
            "fn\targ\t\tvalue\t\textra",
        ] {
            assert!(parse_row(line).is_err());
        }
        for line in [
            "\targ\t\tvalue\t",
            "fn\targ\tinvalid\tvalue\t",
            "fn\targ\t\tvalue\ta;b",
        ] {
            assert!(parse_row(line).is_err());
        }
    }
}
