//! Runs each `call -> output` line in the code blocks of `docs/pages/examples.md`.

use ricemath_numconv::roman::{parse_roman, write_roman};
use ricemath_numconv::{
    parse_radix, write_cardinal, write_mixed, write_ordinal, write_ordinal_number, write_radix,
};

#[cfg(test)]
fn run(call: &str) -> String {
    let (name, rest) = call.split_once('(').expect("call has an open bracket");
    let args: Vec<&str> = rest
        .strip_suffix(')')
        .expect("call has a close bracket")
        .split(", ")
        .collect();
    let mut out = [0_u8; 160];
    match name {
        "write_cardinal" => write_cardinal(args[0].parse().unwrap(), &mut out)
            .unwrap()
            .to_string(),
        "write_ordinal" => write_ordinal(args[0].parse().unwrap(), &mut out)
            .unwrap()
            .to_string(),
        "write_ordinal_number" => write_ordinal_number(args[0].parse().unwrap(), &mut out)
            .unwrap()
            .to_string(),
        "write_roman" => {
            let mut text = String::new();
            write_roman(args[0].parse().unwrap(), &mut text).unwrap();
            text
        }
        "parse_roman" => parse_roman(args[0]).unwrap().to_string(),
        "write_mixed" => write_mixed(args[0].parse().unwrap(), args[1].parse().unwrap(), &mut out)
            .unwrap()
            .to_string(),
        "write_radix" => write_radix(args[0].parse().unwrap(), args[1].parse().unwrap(), &mut out)
            .unwrap()
            .to_string(),
        "parse_radix" => parse_radix(args[0], args[1].parse().unwrap())
            .unwrap()
            .to_string(),
        other => panic!("unknown function {other}"),
    }
}

#[test]
fn each_example_gives_its_output() {
    let root = std::path::PathBuf::from(std::env::var("CARGO_MANIFEST_DIR").unwrap());
    if !root.join("docs/pages").is_dir() {
        println!("docs/pages is not in this package; skip page examples");
        return;
    }
    let page = std::fs::read_to_string(root.join("docs/pages/examples.md")).unwrap();
    let mut in_block = false;
    let mut blocks = 0;
    let mut lines = 0;
    for line in page.lines() {
        if line.starts_with("```") {
            in_block = !in_block;
            blocks += usize::from(in_block);
        } else if in_block {
            let (call, want) = line.split_once(" -> ").expect("line has ' -> '");
            assert_eq!(run(call), want, "{call}");
            lines += 1;
        }
    }
    assert!(blocks >= 3, "need at least three examples");
    assert!(lines >= 3);
}

#[test]
fn guide_index_links_to_complete_examples() {
    let root = std::path::PathBuf::from(std::env::var("CARGO_MANIFEST_DIR").unwrap());
    if !root.join("docs").is_dir() {
        println!("docs is not in this package; skip guide checks");
        return;
    }
    let index = std::fs::read_to_string(root.join("docs/guide/index.md")).unwrap();
    let mut guides = 0;
    for entry in index.lines().filter(|line| line.starts_with("- [")) {
        let (_, link) = entry.split_once("](").unwrap();
        let (name, _) = link.split_once(')').unwrap();
        let page = std::fs::read_to_string(root.join("docs/guide").join(name)).unwrap();
        assert!(page.contains("```rust\n"), "{name}: missing Rust example");
        assert!(page.contains("```python\n"), "{name}: missing Python example");
        guides += 1;
    }
    assert!((4..=8).contains(&guides), "need four to eight guides");
    assert!(index.contains("## Which function do I need?"));
}
