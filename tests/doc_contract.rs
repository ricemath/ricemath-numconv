//! Range, unit and exactness checks for the original public API.

#[cfg(test)]
fn docs(source: &str, name: &str) -> String {
    let start = source
        .find(&format!("pub fn {name}("))
        .or_else(|| source.find(&format!("pub fn {name}<")))
        .expect("public function exists");
    let prefix = source.get(..start).unwrap();
    prefix
        .lines()
        .rev()
        .skip_while(|line| line.starts_with("#["))
        .take_while(|line| line.starts_with("///"))
        .collect::<Vec<_>>()
        .into_iter()
        .rev()
        .map(|line| line.trim_start_matches("///").trim())
        .collect::<Vec<_>>()
        .join(" ")
        .split("# Examples")
        .next()
        .unwrap()
        .replace('`', "")
}

#[cfg(test)]
fn original_functions() -> Vec<(String, String, String, String)> {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    let mut functions = Vec::new();
    for entry in std::fs::read_dir(root.join("spec")).unwrap() {
        let path = entry.unwrap().path();
        if path.extension().is_none_or(|ext| ext != "yaml") {
            continue;
        }
        let spec = std::fs::read_to_string(path).unwrap();
        let modules = spec
            .lines()
            .find_map(|line| line.strip_prefix("module: "))
            .unwrap();
        let range = spec
            .lines()
            .find_map(|line| line.strip_prefix("range_note: "))
            .unwrap();
        let signatures = spec.split_once("signatures: |\n").unwrap().1;
        for signature in signatures.lines().take_while(|line| line.starts_with(' ')) {
            let Some(rest) = signature.trim().strip_prefix("pub fn ") else {
                continue;
            };
            let name = rest.split(['(', '<']).next().unwrap();
            // Measured and generated number forms are outside the original audit.
            if name.ends_with("_u") {
                continue;
            }
            let source = modules
                .split_whitespace()
                .map(|module| std::fs::read_to_string(root.join(module)).unwrap())
                .find(|source| source.contains(&format!("pub fn {name}")))
                .unwrap();
            functions.push((
                name.to_string(),
                signature.to_string(),
                range.to_string(),
                docs(&source, name),
            ));
        }
    }
    functions.sort_by(|left, right| left.0.cmp(&right.0));
    assert_eq!(functions.len(), 26, "original spec function count");
    functions
}

#[cfg(test)]
fn has_bounds(comment: &str, kind: &str) -> bool {
    match kind {
        "i128" => {
            (comment.contains("i128::MIN") && comment.contains("i128::MAX"))
                || (comment.contains("-2^127") && comment.contains("2^127 - 1"))
                || (comment.contains(&i128::MIN.to_string())
                    && comment.contains(&i128::MAX.to_string()))
        }
        "u128" => {
            comment.contains("0 through u128::MAX") || comment.contains("1 through u128::MAX")
        }
        "u64" => comment.contains("1 through u64::MAX"),
        _ => false,
    }
}

#[test]
fn original_doc_ranges_match_specs() {
    for (name, signature, range, comment) in original_functions() {
        assert!(
            comment.contains("# Ranges"),
            "{name}: missing range section; spec: {range}"
        );
        let ranges = comment
            .split_once("# Ranges")
            .unwrap()
            .1
            .split("# Errors")
            .next()
            .unwrap();
        for kind in ["i128", "u128", "u64"] {
            if signature.contains(kind) {
                assert!(range.contains(kind), "{name}: spec range omits {kind}");
                assert!(
                    has_bounds(ranges, kind),
                    "{name}: missing {kind} bounds; spec: {range}"
                );
            }
        }
        if signature.contains("out:") {
            let error = if name == "write_roman" {
                "Write"
            } else {
                "Length"
            };
            assert!(comment.contains(error), "{name}: output storage error");
        }
        if range.contains("3999") {
            assert!(comment.contains("1 through 3999"), "{name}: Roman range");
        }
        if range.contains("base 2 to 36") {
            assert!(comment.contains("2 through 36"), "{name}: base range");
        }
        if name == "fraction_to_decimal_text" {
            assert!(range.contains("digits at most 100"));
            assert!(comment.contains("0 through 100"), "{name}: digit range");
        }
        for token in restrictions(&name) {
            assert!(
                comment.contains(token),
                "{name}: missing restriction {token}; spec: {range}"
            );
        }
    }
}

#[test]
fn doc_extraction_keeps_exact_names_and_attributes() {
    let source = "/// Other function.\npub fn best_fraction_exact() {}\n\n\
        /// dimensionless\n/// # Examples\n/// inches\n#[must_use]\npub fn best_fraction() {}";
    assert_eq!(docs(source, "best_fraction"), "dimensionless ");
    assert!(!has_bounds("0 through u64::MAX", "u64"));
    assert!(!has_bounds("u128::MAX / 10", "u128"));
    assert!(!has_bounds("i128::MAX", "i128"));
}

#[cfg(test)]
fn restrictions(name: &str) -> &'static [&'static str] {
    match name {
        "parse_roman" => &["standard form", "IIII", "IC"],
        "parse_cardinal" => &["and", "extra zero groups", "minus zero", "Overflow"],
        "parse_radix" => &["+", "spaces", "separators", "empty", "Overflow"],
        "parse_negative_radix" => &["Signs", "spaces", "separators", "empty", "Overflow"],
        "parse_balanced_ternary" => &["Empty text", "all other bytes", "Overflow"],
        "decimal_text_to_fraction" | "best_fraction_text" => {
            &["sign", "digits", "point", "exponent", "Overflow"]
        }
        "parse_fraction" => &["sign", "zero denominator", "Overflow"],
        "float_to_fraction_exact"
        | "best_fraction"
        | "nearest_fraction_of"
        | "nearest_fraction_error"
        | "write_feet_inches" => &["finite", "NaN", "infinity", "Overflow"],
        "best_fraction_exact" | "write_mixed" | "write_fraction" => &["den == 0"],
        "is_terminating_decimal" => &["Zero", "false"],
        "decimal_digits_needed" => &["zero", "prime factor"],
        "fraction_to_decimal_text" => &["den == 0", "u128::MAX / 10", "Rounding"],
        _ => &[],
    }
}

#[test]
fn original_doc_units_are_explicit() {
    for (name, _, _, comment) in original_functions() {
        let unit = if name == "write_feet_inches" {
            "inches"
        } else {
            "dimensionless"
        };
        assert!(comment.contains(unit), "{name}: missing {unit} unit");
    }
}

#[test]
fn five_float_comments_state_integer_and_f32_rules() {
    let mut count = 0;
    for (name, signature, _, comment) in original_functions() {
        if signature.contains(": f64") {
            assert!(
                comment.contains("exactly in integers"),
                "{name}: integer exactness"
            );
            assert!(comment.contains("no rounding in f32"), "{name}: f32 rule");
            count += 1;
        }
    }
    assert_eq!(count, 5);
}
