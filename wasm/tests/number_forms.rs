//! Each form of docs/number-forms.tsv is in the JavaScript package, or its page says why not.

const LIST: &str = include_str!("../../docs/number-forms.tsv");
const JS: &str = include_str!("../js/forms.js");
const TYPES: &str = include_str!("../js/forms.d.ts");
const PAGE: &str = include_str!("../js/README.md");

#[cfg(test)]
fn camel(name: &str) -> String {
    let mut out = String::new();
    for (index, part) in name.split('_').enumerate() {
        if index == 0 {
            out.push_str(part);
        } else {
            out.push_str(&part[..1].to_uppercase());
            out.push_str(&part[1..]);
        }
    }
    out
}

#[test]
fn every_listed_form_is_present_or_explained_on_the_page() {
    let mut checked = 0;
    for line in LIST.lines().skip(1) {
        let cells: Vec<&str> = line.split('\t').collect();
        let name = camel(cells[1]);
        for (column, ending) in [(3, "F32"), (5, "Ratio")] {
            let function = format!("{name}{ending}");
            if cells[column] == "-" {
                assert!(
                    !JS.contains(&format!("export function {function}(")),
                    "{function} is not in the list"
                );
            } else {
                assert!(
                    JS.contains(&format!("export function {function}(")),
                    "no {function}"
                );
                assert!(
                    TYPES.contains(&format!("export function {function}(")),
                    "no type {function}"
                );
                checked += 1;
            }
        }
        if cells[3] == "-" && cells[5] == "-" {
            assert!(
                PAGE.contains(&format!("`{name}`")),
                "the page does not name {name} as a function without number forms"
            );
        }
    }
    assert_eq!(checked, 8);
}

#[test]
fn the_generated_files_say_so_in_the_first_line() {
    assert!(JS.starts_with("// @generated"));
    assert!(TYPES.starts_with("// @generated"));
}
