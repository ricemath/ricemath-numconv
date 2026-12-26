//! The release workflow tests the crate package as a user gets it.

use std::fs;

fn read(path: &str) -> String {
    fs::read_to_string(format!("{}/../{path}", env!("CARGO_MANIFEST_DIR")))
        .unwrap_or_else(|e| format!("unreadable {path}: {e}"))
}

fn job<'a>(text: &'a str, name: &str) -> &'a str {
    let Some(start) = text.find(&format!("\n  {name}:")) else {
        return "";
    };
    let rest = text.get(start + 1..).unwrap_or("");
    let end = rest.find("\n\n  ").unwrap_or(rest.len());
    rest.get(..end).unwrap_or("")
}

#[test]
fn release_ci_calls_the_shared_platform_tests() {
    assert!(
        read(".github/workflows/release-ci.yml")
            .contains("uses: ./.github/workflows/platform-tests.yml")
    );
}

#[test]
fn each_job_tests_the_unpacked_package() {
    let text = read(".github/workflows/platform-tests.yml");
    for name in ["native", "musl", "emulated"] {
        let body = job(&text, name);
        assert!(
            body.contains("cargo package --no-verify --allow-dirty --locked"),
            "{name}"
        );
        assert!(body.contains("tar -xzf"), "{name}");
        assert!(body.contains("package-test"), "{name}");
    }
    assert!(job(&text, "emulated").contains("cross test --release --target"));
    assert!(job(&text, "emulated").contains("CROSS_CONFIG"));
}

#[test]
fn native_and_alpine_check_for_exactly_one_crate_file() {
    let text = read(".github/workflows/platform-tests.yml");
    for name in ["native", "musl", "emulated"] {
        assert!(
            job(&text, name).contains("expected exactly one .crate file"),
            "{name}"
        );
    }
}

#[test]
fn windows_path_goes_through_cygpath() {
    let text = read(".github/workflows/platform-tests.yml");
    assert!(job(&text, "native").contains("cygpath -u"));
}

#[test]
fn cross_config_has_one_table_per_target() {
    let text = read(".github/workflows/platform-tests.yml");
    let config = read(".github/cross.toml");
    let emulated = job(&text, "emulated");
    for target in [
        "i686-unknown-linux-gnu",
        "armv7-unknown-linux-gnueabihf",
        "s390x-unknown-linux-gnu",
        "riscv64gc-unknown-linux-gnu",
        "powerpc64le-unknown-linux-gnu",
    ] {
        assert!(emulated.contains(target));
        assert!(config.contains(&format!("[target.{target}]")), "{target}");
    }
}
