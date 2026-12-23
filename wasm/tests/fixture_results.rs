//! The fixture results program: line count, line format, exceptions and repeatability.

#[path = "../examples/fixture_results.rs"]
mod program;

const FIXTURES: &str = include_str!("../../tests/fixtures/values.tsv");

/// The entry point of the program stays in use in this test crate.
const _: fn() -> std::process::ExitCode = program::main;

#[cfg(test)]
fn r_lines(body: &str) -> Vec<&str> {
    body.lines().filter(|l| l.starts_with("R\t")).collect()
}

#[test]
fn counts_agree_with_the_fixture_rows() {
    let rows = FIXTURES.lines().skip(2).count();
    let (body, problems) = program::render();
    assert!(problems.is_empty(), "{problems:?}");
    let lines = r_lines(&body);
    assert_eq!(lines.len() + program::EXCEPTIONS.len(), rows);
    let end = format!("END {}", lines.len());
    assert_eq!(body.lines().last(), Some(end.as_str()));
    assert!(body.ends_with('\n'));
}

#[test]
fn the_exception_list_is_exact() {
    assert!(program::EXCEPTIONS.is_empty());
}

#[test]
fn each_line_has_eight_fields() {
    let (body, _) = program::render();
    for line in r_lines(&body) {
        let fields: Vec<&str> = line.split('\t').collect();
        assert_eq!(fields.len(), 8, "{line}");
        assert_eq!(fields[1], "text");
        assert!(fields[2].parse::<usize>().is_ok(), "{line}");
        assert!(fields[3].contains(':'), "{line}");
        assert!(fields[6].parse::<i32>().is_ok(), "{line}");
        assert!(!fields[4].is_empty() && !fields[5].is_empty() && !fields[7].is_empty());
    }
}

#[test]
fn function_numbers_follow_the_sorted_names() {
    let (body, _) = program::render();
    let mut seen = std::collections::BTreeMap::new();
    for line in r_lines(&body) {
        let fields: Vec<&str> = line.split('\t').collect();
        let name = fields[3].split(':').next().unwrap();
        seen.insert(name, fields[2].parse::<usize>().unwrap());
    }
    let numbers: Vec<usize> = seen.values().copied().collect();
    assert_eq!(numbers, (0..seen.len()).collect::<Vec<_>>());
}

#[test]
fn two_runs_give_equal_text() {
    assert_eq!(program::render(), program::render());
}
