//! Runs each `call -> output` line in the code blocks of `docs/pages/examples.md`.

use ricemath_numconv::roman::{parse_roman, write_roman};
use ricemath_numconv::{
    parse_radix, write_cardinal, write_mixed, write_ordinal, write_ordinal_number, write_radix,
};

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
    let page = std::fs::read_to_string(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/docs/pages/examples.md"
    ))
    .unwrap();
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
