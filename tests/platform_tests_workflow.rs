//! Checks the platform test workflow: the Alpine package lookup and the emulator step.

#![cfg(test)]

use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

const WORKFLOW: &str = include_str!("../.github/workflows/platform-tests.yml");

/// Returns the Alpine lookup lines, from the package root line to the `.crate` file check.
#[cfg(unix)]
fn alpine_lookup() -> String {
    let lines: Vec<&str> = WORKFLOW.lines().collect();
    let start = lines
        .iter()
        .position(|line| {
            line.trim_start()
                .starts_with("package_root=\"${CARGO_TARGET_DIR:-target}/package\"")
        })
        .expect("the Alpine script sets package_root");
    let end = lines
        .iter()
        .position(|line| line.contains("found no match for $1"))
        .expect("the Alpine script checks for one .crate file");
    assert!(start < end, "the lookup lines are in order");
    lines[start..=end].join("\n")
}

/// Creates an empty folder with `count` .crate files under target/package.
#[cfg(unix)]
fn package_folder(count: usize) -> PathBuf {
    let stamp = std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .expect("clock after 1970")
        .as_nanos();
    let root = std::env::temp_dir().join(format!(
        "platform-tests-{}-{count}-{stamp}",
        std::process::id()
    ));
    let package = root.join("target").join("package");
    fs::create_dir_all(&package).expect("create package folder");
    for index in 0..count {
        fs::write(package.join(format!("demo-crate-0.{index}.0.crate")), b"").expect("write crate");
    }
    root
}

/// Runs the lookup with sh in `folder`. Globbing is off first, as the job leaves it after the flag split.
#[cfg(unix)]
fn run_lookup(folder: &Path) -> i32 {
    let script = format!("set -eu\nset -f\n{}\n", alpine_lookup());
    let status = Command::new("sh")
        .arg("-c")
        .arg(script)
        .current_dir(folder)
        .env("CRATE_NAME", "demo-crate")
        .env_remove("CARGO_TARGET_DIR")
        .status()
        .expect("run sh");
    status.code().expect("exit code")
}

#[cfg(unix)]
#[test]
fn alpine_lookup_finds_exactly_one_crate_file() {
    for (count, expected) in [(1, 0), (0, 1), (2, 1)] {
        let folder = package_folder(count);
        let code = run_lookup(&folder);
        let _ = fs::remove_dir_all(&folder);
        assert_eq!(code, expected, "with {count} .crate files");
    }
}

#[test]
fn emulator_step_comes_before_the_tests() {
    let emulated = WORKFLOW
        .find("\n  emulated:\n")
        .expect("the emulated job exists");
    let job = &WORKFLOW[emulated..];
    let register = job
        .find("docker run --privileged --rm tonistiigi/binfmt --install all")
        .expect("the emulator is registered");
    let check = job
        .find("docker run --rm --privileged tonistiigi/binfmt --version")
        .expect("the emulator version is read");
    let tests = job
        .find("name: Test root package under cross and QEMU")
        .expect("the test step exists");
    assert!(
        register < check,
        "the version check follows the registration"
    );
    assert!(check < tests, "the version check comes before the tests");
    assert!(job[check..tests].contains("-lt 8"), "versions below 8 fail");
}
