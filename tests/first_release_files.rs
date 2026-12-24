//! Checks the files of the first release: three workflows, the Go licence files and the release guide.

use std::fs;

fn read(path: &str) -> String {
    fs::read_to_string(format!("{}/{path}", env!("CARGO_MANIFEST_DIR")))
        .unwrap_or_else(|error| panic!("{path}: {error}"))
}

/// Every `uses:` line is pinned to a full 40-digit commit id.
fn assert_pinned(text: &str, name: &str) {
    for line in text
        .lines()
        .filter(|l| l.trim_start().starts_with("- uses:") || l.trim_start().starts_with("uses:"))
    {
        let spec = line.split("uses:").nth(1).unwrap_or("").trim();
        let id = spec
            .split('@')
            .nth(1)
            .unwrap_or("")
            .split_whitespace()
            .next()
            .unwrap_or("");
        assert!(
            id.len() == 40 && id.bytes().all(|b| b.is_ascii_hexdigit()),
            "{name}: action not pinned: {line}"
        );
    }
}

#[test]
fn workflows_publish_only_for_their_own_tag_and_keep_no_registry_token() {
    let release = read(".github/workflows/release.yml");
    let npm = read(".github/workflows/npm.yml");
    let cpan = read(".github/workflows/cpan.yml");
    for (name, text) in [("release", &release), ("npm", &npm), ("cpan", &cpan)] {
        assert!(text.contains("workflow_dispatch:"), "{name}");
        assert_pinned(text, name);
        for line in text.lines().filter(|l| !l.trim_start().starts_with('#')) {
            assert!(
                !line.contains("NPM_TOKEN") && !line.contains("secrets.CARGO"),
                "{name}"
            );
        }
        assert!(!text.contains('\t'), "{name}: tab in YAML");
    }
    assert!(!release.contains("secrets."));
    assert!(!npm.contains("secrets."));
    // CPAN has no trusted publishing: only the PAUSE login comes from the secrets.
    for line in cpan.lines().filter(|l| l.contains("secrets.")) {
        assert!(line.contains("secrets.PAUSE_USER") || line.contains("secrets.PAUSE_PASSWORD"));
    }
    assert!(release.contains("tags: [\"v*\"]"));
    assert!(release.contains("if: startsWith(github.ref, 'refs/tags/v')"));
    assert!(release.contains("id-token: write"));
    assert!(npm.contains("tags: ['npm-v*']"));
    assert!(npm.contains("startsWith(github.ref_name, 'npm-v')"));
    assert!(cpan.contains("tags: [\"perl-v*\"]"));
    assert!(cpan.contains("startsWith(github.ref, 'refs/tags/perl-v')"));
    assert!(!cpan.contains("refs/tags/v'"));
}

#[test]
fn workflows_use_scripts_that_exist() {
    assert!(read(".github/workflows/npm.yml").contains("bash wasm/build-npm.sh"));
    assert!(read("wasm/build-npm.sh").contains("ricemath-numconv-wasm"));
    assert!(read("wasm/tests/package.mjs").contains("npm"));
    assert!(!read(".github/workflows/npm.yml").contains("ricemath-conv"));
    assert!(!read(".github/workflows/cpan.yml").contains("Conv-"));
    assert!(read("perl/Makefile.PL").contains("Math::RiceMath::Numconv"));
}

#[test]
fn go_has_licence_files_and_the_module_path() {
    for name in ["LICENSE-MIT", "LICENSE-APACHE", "NOTICE"] {
        assert_eq!(read(name), read(&format!("go/{name}")), "{name}");
    }
    assert!(read("go/go.mod").starts_with("module ricemath.com/numconv\n"));
    assert!(!read("go/CHANGELOG.md").is_empty());
    assert!(!read("go/INSTALL.md").is_empty());
}

#[test]
fn release_guide_names_each_registry_tag_and_check() {
    let text = read("docs/release-first.md");
    for needle in [
        "crates.io",
        "npm",
        "CPAN",
        "Go",
        "`v<version>`",
        "`npm-v<version>`",
        "`perl-v<version>`",
        "`go/v<version>`",
        "Check:",
    ] {
        assert!(text.contains(needle), "{needle}");
    }
    assert_eq!(text.matches("Check:").count(), 4);
}
