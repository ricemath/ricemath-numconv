//! Checks reference examples and runs the Rust examples in the task guides.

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
    if !root.join("docs/guide").is_dir() {
        println!("docs/guide is not in this package; skip guide checks");
        return;
    }
    let index = std::fs::read_to_string(root.join("docs/guide/index.md")).unwrap();
    let mut guides = 0;
    for entry in index.lines().filter(|line| line.starts_with("- [")) {
        let (_, link) = entry.split_once("](").unwrap();
        let (name, _) = link.split_once(')').unwrap();
        let page = std::fs::read_to_string(root.join("docs/guide").join(name)).unwrap();
        assert!(page.contains("```rust\n"), "{name}: missing Rust example");
        if name == "numbers-with-an-uncertainty.md" {
            assert!(page.contains("nearest_fraction_error_u"));
            assert!(
                !page.contains("```python\n"),
                "no measured Python call exists"
            );
        } else {
            assert!(
                page.contains("```python\n"),
                "{name}: missing Python example"
            );
        }
        guides += 1;
    }
    assert!((4..=8).contains(&guides), "need four to eight guides");
    assert!(index.contains("## Which function do I need?"));
}

#[cfg(test)]
fn artifact_dirs(root: &std::path::Path, depth: usize, dirs: &mut Vec<std::path::PathBuf>) {
    if !root.is_dir() {
        return;
    }
    dirs.push(root.to_path_buf());
    if depth > 0 {
        for entry in std::fs::read_dir(root).unwrap() {
            let path = entry.unwrap().path();
            if path.is_dir() {
                artifact_dirs(&path, depth - 1, dirs);
            }
        }
    }
}

#[cfg(test)]
fn compiled_library(dirs: &[std::path::PathBuf], prefix: &str) -> std::path::PathBuf {
    dirs.iter()
        .flat_map(|dir| std::fs::read_dir(dir).unwrap())
        .map(|entry| entry.unwrap().path())
        .filter(|path| {
            path.file_name()
                .unwrap()
                .to_string_lossy()
                .starts_with(prefix)
                && path
                    .extension()
                    .is_some_and(|extension| extension == "rlib")
        })
        .max_by_key(|path| path.metadata().unwrap().modified().unwrap())
        .expect("compiled library exists in the Cargo profile")
}

#[cfg(test)]
fn rustdoc_guide(page: &std::path::Path) -> std::process::Output {
    let executable = std::env::current_exe().unwrap();
    let profile = executable
        .ancestors()
        .find(|path| path.join("build").is_dir())
        .expect("Cargo profile contains build artifacts");
    let mut dirs = Vec::new();
    artifact_dirs(&profile.join("deps"), 0, &mut dirs);
    artifact_dirs(&profile.join("build"), 3, &mut dirs);
    let library = compiled_library(&dirs, "libricemath_numconv-");
    let numbers = compiled_library(&dirs, "libricemath_core-");
    let mut command = std::process::Command::new("rustdoc");
    command
        .arg("--extern")
        .arg(format!("num_core={}", numbers.display()));
    for dir in dirs {
        command
            .arg("-L")
            .arg(format!("dependency={}", dir.display()));
    }
    command
        .arg("--test")
        .arg("--edition=2024")
        .arg(page)
        .arg("--extern")
        .arg(format!("ricemath_numconv={}", library.display()))
        .output()
        .unwrap()
}

#[test]
fn every_rust_guide_example_runs() {
    let root = std::path::PathBuf::from(std::env::var("CARGO_MANIFEST_DIR").unwrap());
    let folder = root.join("docs/guide");
    if !folder.is_dir() {
        println!("docs/guide is not in this package; skip guide examples");
        return;
    }
    for entry in std::fs::read_dir(folder).unwrap() {
        let path = entry.unwrap().path();
        if path.extension().is_some_and(|extension| extension == "md") {
            let result = rustdoc_guide(&path);
            assert!(
                result.status.success(),
                "{}: {}{}",
                path.display(),
                String::from_utf8_lossy(&result.stdout),
                String::from_utf8_lossy(&result.stderr)
            );
        }
    }
}

#[test]
fn wrong_guide_result_fails() {
    let root = std::path::PathBuf::from(std::env::var("CARGO_MANIFEST_DIR").unwrap());
    if !root.join("docs/guide").is_dir() {
        println!("docs/guide is not in this package; skip guide mutation check");
        return;
    }
    let page = std::fs::read_to_string(root.join("docs/guide/convert-an-integer-base.md")).unwrap();
    let wrong = page.replacen("assert_eq!(text, \"-ff\")", "assert_eq!(text, \"-fe\")", 1);
    assert_ne!(page, wrong, "mutation must change the documented result");
    let target = root.join("target");
    std::fs::create_dir_all(&target).unwrap();
    let path = target.join(format!("wrong-guide-{}.md", std::process::id()));
    std::fs::write(&path, wrong).unwrap();
    let result = rustdoc_guide(&path);
    std::fs::remove_file(path).unwrap();
    assert!(!result.status.success(), "wrong example result must fail");
    assert!(
        String::from_utf8_lossy(&result.stdout).contains("assertion `left == right` failed"),
        "failure must come from the result assertion: {}{}",
        String::from_utf8_lossy(&result.stdout),
        String::from_utf8_lossy(&result.stderr)
    );
}

#[test]
fn uncertainty_guide_explains_exact_inputs_before_measured_calls() {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("docs/guide").is_dir() {
        println!("docs/guide is not in this package; skip uncertainty guide checks");
        return;
    }
    let page =
        std::fs::read_to_string(root.join("docs/guide/numbers-with-an-uncertainty.md")).unwrap();
    let sections: Vec<_> = page.split("\n## ").collect();
    assert!(sections[0].contains("nearest_fraction_error(0.125, 16)?"));
    assert!(sections[1].starts_with("Without uncertainty nothing changes\n"));
    assert!(sections[1].contains("standard deviation"));
    assert!(sections[1].contains("std_dev = 0"));
    assert!(sections[1].contains("exact number"));
    let outputs: Vec<_> = page
        .lines()
        .filter(|line| line.starts_with("Output"))
        .collect();
    assert_eq!(outputs.len(), 3);
    for line in outputs {
        let output = line.split('`').nth(1).unwrap();
        assert!(
            page.contains(&format!("\"{output}\"")),
            "output needs an executable assertion: {line}"
        );
    }
    for path in [
        "README.md",
        "docs/guide/index.md",
        "docs/pages/functions.md",
    ] {
        let text = std::fs::read_to_string(root.join(path)).unwrap();
        assert!(text.contains("numbers-with-an-uncertainty.md"), "{path}");
    }
}

#[test]
fn wrong_uncertainty_guide_result_fails() {
    let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("docs/guide").is_dir() {
        println!("docs/guide is not in this package; skip uncertainty mutation check");
        return;
    }
    let page =
        std::fs::read_to_string(root.join("docs/guide/numbers-with-an-uncertainty.md")).unwrap();
    let wrong = page.replacen(
        "plain: 0.0000; measured: 0.0000 +/- 0.0010",
        "plain: 0.0000; measured: 0.0000 +/- 0.0020",
        1,
    );
    assert_ne!(page, wrong);
    let target = root.join("target");
    std::fs::create_dir_all(&target).unwrap();
    let path = target.join(format!("wrong-uncertainty-guide-{}.md", std::process::id()));
    std::fs::write(&path, wrong).unwrap();
    let result = rustdoc_guide(&path);
    std::fs::remove_file(path).unwrap();
    assert!(!result.status.success());
    assert!(String::from_utf8_lossy(&result.stdout).contains("assertion `left == right` failed"));
}
