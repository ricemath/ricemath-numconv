#![cfg(unix)]

//! Test of tools/lint.sh in a temporary git repository with a false linter on its own PATH.

// The crate package has no tools/ folder: the test then prints a message and passes.

#[cfg(unix)]
use std::fs;
#[cfg(unix)]
use std::os::unix::fs::PermissionsExt;
#[cfg(unix)]
use std::path::{Path, PathBuf};
#[cfg(unix)]
use std::process::{Command, Output};

#[cfg(unix)]
fn git(dir: &Path, args: &[&str]) {
    let status = Command::new("git")
        .args(args)
        .current_dir(dir)
        .status()
        .expect("git runs");
    assert!(status.success(), "git {args:?} failed");
}

#[cfg(unix)]
fn tool(dir: &Path, name: &str, body: &str) {
    let path = dir.join(name);
    fs::write(&path, format!("#!/bin/sh\n{body}\n")).expect("write tool");
    fs::set_permissions(&path, fs::Permissions::from_mode(0o755)).expect("chmod tool");
}

/// Builds the repository: the script, folders capi and go, one commit known to a remote.
#[cfg(unix)]
fn repository(name: &str) -> Option<(PathBuf, PathBuf)> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let script = root.join("tools/lint.sh");
    if !script.is_file() {
        println!("lint_script: tools/lint.sh not found here, test skipped");
        return None;
    }
    if Command::new("git").arg("--version").output().is_err() {
        println!("lint_script: git not available, test skipped");
        return None;
    }
    let dir = std::env::temp_dir().join(format!("lint-script-{name}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    fs::create_dir_all(dir.join("tools")).expect("tools folder");
    fs::create_dir_all(dir.join("capi/include")).expect("capi folder");
    fs::create_dir_all(dir.join("go")).expect("go folder");
    fs::copy(&script, dir.join("tools/lint.sh")).expect("copy script");
    fs::write(dir.join("capi/include/a.h"), "int a;\n").expect("header");
    fs::write(dir.join("go/a.go"), "package a\n").expect("go file");
    git(&dir, &["init", "-q"]);
    git(&dir, &["config", "user.email", "t@example.org"]);
    git(&dir, &["config", "user.name", "t"]);
    git(&dir, &["add", "-A"]);
    git(&dir, &["commit", "-q", "-m", "base"]);
    git(&dir, &["update-ref", "refs/remotes/origin/main", "HEAD"]);
    let bin = dir.join("bin");
    fs::create_dir_all(&bin).expect("bin folder");
    // The false linters: the C compiler fails when the marker file exists; the others pass.
    for name in ["cc", "c++"] {
        tool(&bin, name, "test ! -e \"$FALSE_FAIL\"");
    }
    tool(&bin, "gofmt", "exit 0");
    tool(&bin, "go", "exit 0");
    tool(&bin, "golangci-lint", "exit 0");
    Some((dir, bin))
}

#[cfg(unix)]
fn run(dir: &Path, bin: &Path, fail: bool, args: &[&str]) -> Output {
    let path = format!("{}:/usr/bin:/bin", bin.display());
    Command::new("sh")
        .arg("tools/lint.sh")
        .args(args)
        .current_dir(dir)
        .env("PATH", path)
        .env("FALSE_FAIL", if fail { "/" } else { "/nonexistent-marker" })
        .output()
        .expect("sh runs")
}

#[cfg(unix)]
#[test]
fn clean_branch_names_no_language() {
    let Some((dir, bin)) = repository("clean") else {
        return;
    };
    let out = run(&dir, &bin, false, &[]);
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(out.status.success(), "{text}");
    assert!(!text.contains("lint:"), "{text}");
}

#[cfg(unix)]
#[test]
fn a_new_file_lints_only_its_language() {
    let Some((dir, bin)) = repository("new") else {
        return;
    };
    fs::write(dir.join("go/new.go"), "package a\n").expect("new file");
    let out = run(&dir, &bin, false, &[]);
    let text = String::from_utf8_lossy(&out.stdout);
    assert!(out.status.success(), "{text}");
    assert!(text.contains("lint: go is done"), "{text}");
    assert!(!text.contains("capi"), "{text}");
}

#[cfg(unix)]
#[test]
fn a_finding_exits_1_and_names_the_language() {
    let Some((dir, bin)) = repository("finding") else {
        return;
    };
    fs::write(dir.join("capi/include/b.h"), "int b;\n").expect("new header");
    git(&dir, &["add", "-A"]);
    let out = run(&dir, &bin, true, &[]);
    let text = String::from_utf8_lossy(&out.stdout);
    assert_eq!(out.status.code(), Some(1), "{text}");
    assert!(text.contains("lint: capi has findings"), "{text}");
}
