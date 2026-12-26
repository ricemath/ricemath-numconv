//! Checks that `tools/check_pages.py` fails for a user page without the footer.

use std::fs;
use std::path::PathBuf;
use std::process::Command;

fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
}

fn check_page(path: &str) -> (bool, String) {
    let out = Command::new("python3")
        .current_dir(root())
        .args(["-I", "tools/check_pages.py", "--page", path])
        .output()
        .expect("python3 runs");
    (
        out.status.success(),
        String::from_utf8_lossy(&out.stdout).into_owned(),
    )
}

#[test]
fn a_page_without_the_footer_fails_and_is_named() {
    let dir = root().join("target/user-pages-test");
    fs::create_dir_all(&dir).expect("folder");
    let page = dir.join("page.md");
    fs::write(&page, "# Title\n\nText.\n").expect("page");
    let (ok, text) = check_page(page.to_str().expect("utf-8 path"));
    assert!(!ok);
    assert!(text.contains("page.md: missing: justanyone.com"), "{text}");
    assert!(
        text.contains("page.md: missing: <!-- user-page -->"),
        "{text}"
    );
}

#[test]
fn the_readme_has_the_sections_and_the_footer() {
    let (ok, text) = check_page("README.md");
    assert!(ok, "{text}");
    let readme = fs::read_to_string(root().join("README.md")).expect("README.md");
    assert!(readme.starts_with("# ricemath-numconv\n"));
    for part in [
        "\n## Install",
        "\n## Quick start",
        "\n## Functions",
        "\n## Release notes",
    ] {
        assert!(readme.contains(part), "{part}");
    }
}
