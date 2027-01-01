//! Check that the five fraction functions have no open uncertainty marks.
#![cfg(test)]

use std::{env, fs, path::PathBuf};

#[test]
fn fraction_functions_have_no_open_uncertainty_marks() -> Result<(), Box<dyn core::error::Error>> {
    let root = PathBuf::from(env::var("CARGO_MANIFEST_DIR")?);
    let lists = root.join("docs/number-forms");
    if !lists.is_dir() {
        println!("number-form lists are absent from the unpacked package; no marks to check");
        return Ok(());
    }
    for (module, name) in [
        ("fraction/exact", "best_fraction"),
        ("fraction/exact", "float_to_fraction_exact"),
        ("fraction/exact", "nearest_fraction_error"),
        ("fraction/exact", "nearest_fraction_of"),
        ("fraction/exact", "write_feet_inches"),
    ] {
        let text = fs::read_to_string(lists.join(format!("{module}.tsv")))?;
        let mut lines = text.lines();
        let reason_column = lines
            .next()
            .ok_or("number-form list has no header")?
            .split('\t')
            .position(|column| column == "reason")
            .ok_or("number-form list has no reason column")?;
        let row = lines
            .find(|line| line.split('\t').next() == Some(name))
            .ok_or_else(|| format!("{module}::{name}: missing number-form row"))?;
        let reason = row
            .split('\t')
            .nth(reason_column)
            .ok_or_else(|| format!("{module}::{name}: missing reason column"))?;
        assert!(
            !reason.to_ascii_lowercase().contains("to do"),
            "{module}::{name}: open reason: {reason}"
        );
    }
    Ok(())
}
