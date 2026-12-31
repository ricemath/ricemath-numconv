//! Checks that the Maven and C archive workflows both list the six platforms.

use std::fs;

fn read(relative: &str) -> String {
    fs::read_to_string(format!("{}/{relative}", env!("CARGO_MANIFEST_DIR"))).unwrap()
}

#[test]
fn maven_matrix_has_windows_aarch64_entry() {
    let text = read(".github/workflows/maven.yml");
    let entry = "- target: aarch64-pc-windows-msvc\n            os: windows-11-arm\n            platform: windows-aarch64\n            file: ricemath_numconv_capi.dll";
    assert!(text.contains(entry));
    let matrix = text
        .split("matrix:")
        .nth(1)
        .unwrap()
        .split("runs-on:")
        .next()
        .unwrap();
    assert_eq!(matrix.matches("- target: ").count(), 6);
}

#[test]
fn maven_package_counts_six_native_files() {
    let text = read(".github/workflows/maven.yml");
    assert!(text.contains("-eq 6"));
    assert!(!text.contains("-eq 5"));
}

#[test]
fn maven_replay_runs_on_windows_aarch64() {
    let text = read(".github/workflows/maven.yml");
    assert!(text.contains(
        "os: [ubuntu-24.04, ubuntu-24.04-arm, macos-15-intel, macos-15, windows-2025, windows-11-arm]"
    ));
}

#[test]
fn c_release_publish_counts_ten_archives() {
    let text = read(".github/workflows/c-release.yml");
    assert!(text.contains("test \"${#archives[@]}\" -eq 10"));
    let release = text.split("\n  release:").nth(1).unwrap();
    assert!(release.contains("aarch64-pc-windows-msvc"));
    assert!(release.contains("-eq 10"));
}
