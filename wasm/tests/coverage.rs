//! Each public function of the Rust crate has a wasm export, a JavaScript function and a type.

const SOURCES: [&str; 4] = [
    include_str!("../../src/parse.rs"),
    include_str!("../../src/radix.rs"),
    include_str!("../../src/roman.rs"),
    include_str!("../../src/words.rs"),
];
const WASM: &str = include_str!("../src/lib.rs");
const JS: &str = include_str!("../js/index.js");
const TYPES: &str = include_str!("../js/index.d.ts");

#[cfg(test)]
fn public_functions() -> Vec<&'static str> {
    let mut names = Vec::new();
    for source in SOURCES {
        for line in source.lines() {
            if let Some(rest) = line.strip_prefix("pub fn ") {
                let end = rest.find(['(', '<']).unwrap();
                names.push(&rest[..end]);
            }
        }
    }
    names
}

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
fn every_public_function_has_an_export_a_javascript_function_and_a_type() {
    let names = public_functions();
    assert_eq!(names.len(), 12, "{names:?}");
    for name in names {
        let export = format!("pub extern \"C\" fn numconv_{name}(");
        assert!(WASM.contains(&export), "no wasm export for {name}");
        let js = camel(name);
        assert!(
            JS.contains(&format!("export function {js}(")),
            "no JavaScript function {js}"
        );
        assert!(
            TYPES.contains(&format!("export function {js}(")),
            "no type for {js}"
        );
    }
}

#[test]
fn the_error_class_is_typed() {
    assert!(JS.contains("export class NumconvError"));
    assert!(TYPES.contains("export class NumconvError"));
}
