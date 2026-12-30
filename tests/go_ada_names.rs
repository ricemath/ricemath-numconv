//! Checks the final names and fields of the Go module and the Ada crate.
//! A folder that is not in the unpacked crate file prints a message and passes.

use std::fs;
use std::path::Path;

fn root() -> String {
    env!("CARGO_MANIFEST_DIR").to_string()
}

fn read(path: &str) -> String {
    fs::read_to_string(format!("{}/{path}", root()))
        .unwrap_or_else(|error| panic!("{path}: {error}"))
}

/// True when the folder is there. A missing folder prints a message and skips the test.
fn folder_present(name: &str) -> bool {
    let present = Path::new(&root()).join(name).is_dir();
    if !present {
        eprintln!("skipped: folder {name}/ is not in this copy");
    }
    present
}

#[test]
fn go_module_has_its_final_name_and_package_comment() {
    if !folder_present("go") {
        return;
    }
    let module = read("go/go.mod");
    assert!(
        module.starts_with("module ricemath.com/numconv\n"),
        "go/go.mod: wrong module path"
    );
    let doc = read("go/doc.go");
    assert!(
        doc.starts_with("// Package numconv "),
        "go/doc.go: package comment"
    );
    assert!(
        doc.contains("\npackage numconv\n"),
        "go/doc.go: package clause"
    );
    assert!(doc.contains("Example:"), "go/doc.go: no example");
    assert!(
        doc.contains("go/README.md"),
        "go/doc.go: no pointer to the function list"
    );
    let readme = read("go/README.md");
    assert!(readme.contains("Module path: `ricemath.com/numconv`. Package: `numconv`."));
}

#[test]
fn ada_crate_has_its_final_name_and_author_fields() {
    if !folder_present("ada") {
        return;
    }
    let alire = read("ada/alire.toml");
    assert!(
        alire.contains("name = \"ricemath_numconv\"\n"),
        "ada: crate name"
    );
    assert!(
        alire.contains("licenses = \"MIT OR Apache-2.0\"\n"),
        "ada: licence"
    );
    assert!(
        alire.contains("authors = [\"Kevin J. Rice\"]\n"),
        "ada: authors"
    );
    assert!(
        alire.contains("project-files = [\"ricemath_numconv.gpr\"]\n"),
        "ada: project file"
    );
    read("ada/ricemath_numconv.gpr");
}
