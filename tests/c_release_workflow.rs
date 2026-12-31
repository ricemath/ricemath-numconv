//! Checks of the C archive workflow file.

use std::fs;

fn workflow() -> String {
    let path = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/.github/workflows/c-release.yml"
    );
    fs::read_to_string(path).unwrap()
}

#[test]
fn each_action_has_a_full_commit_id() {
    let text = workflow();
    let mut count = 0;
    for line in text.lines() {
        let Some(rest) = line.trim().strip_prefix("- uses:") else {
            continue;
        };
        let reference = rest.split_whitespace().next().unwrap();
        let (_, id) = reference.split_once('@').unwrap();
        assert_eq!(id.len(), 40, "{line}");
        assert!(id.bytes().all(|b| b.is_ascii_hexdigit()), "{line}");
        count += 1;
    }
    assert!(count >= 3);
}

#[test]
fn no_retired_runner_and_no_shared_workflow_call() {
    let text = workflow();
    assert!(!text.contains("macos-13"));
    assert!(!text.contains("macos-14"));
    assert!(!text.contains("uses: ricemath/"));
}

#[test]
fn names_match_cargo_toml() {
    let text = workflow();
    let root = fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/Cargo.toml")).unwrap();
    assert!(root.contains("name = \"ricemath-numconv\""));
    assert!(root.contains("name = \"ricemath_numconv\""));
    let capi = fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/capi/Cargo.toml")).unwrap();
    assert!(capi.contains("name = \"ricemath-numconv-capi\""));
    assert!(capi.contains("name = \"ricemath_numconv_capi\""));
    assert!(text.contains("LIB_CAPI_PACKAGE: ricemath-numconv-capi"));
    assert!(text.contains("LIB_CAPI_FILE: ricemath_numconv_capi"));
    assert!(text.contains("LIB_HEADER: ricemath_numconv.h"));
    assert!(!text.contains("roots"));
}

#[test]
fn only_a_tag_publishes() {
    let text = workflow();
    assert!(text.contains("tags: ['v*', 'c-v*']"));
    assert!(text.contains("workflow_dispatch:"));
    let release = text.split("\n  release:").nth(1).unwrap();
    assert!(release.contains("github.event_name == 'push'"));
    assert!(release.contains("refs/tags/v"));
    assert!(release.contains("refs/tags/c-v"));
    assert!(
        !text
            .split("\n  release:")
            .next()
            .unwrap()
            .contains("gh release")
    );
}

#[test]
fn six_targets_in_build_matrix_and_publish_list() {
    let text = workflow();
    let targets = [
        "x86_64-unknown-linux-gnu",
        "aarch64-unknown-linux-gnu",
        "x86_64-apple-darwin",
        "aarch64-apple-darwin",
        "x86_64-pc-windows-msvc",
        "aarch64-pc-windows-msvc",
    ];
    let build = text
        .split("\n  build:")
        .nth(1)
        .unwrap()
        .split("\n  release:")
        .next()
        .unwrap();
    let release = text.split("\n  release:").nth(1).unwrap();
    for target in targets {
        assert!(build.contains(&format!("- target: {target}")), "{target}");
        assert!(release.contains(target), "{target}");
    }
    assert_eq!(build.matches("- target: ").count(), 10);
    assert_eq!(build.matches("level: baseline").count(), 6);
    assert!(build.contains("os: windows-11-arm"));
    assert!(build.contains("vs_arch: arm64"));
    assert!(build.contains("vs_arch: x64"));
    assert!(text.contains("-arch=$env:VS_ARCH"));
    assert!(release.contains("-eq 10"));
}

#[test]
fn levels_have_flags_without_fma_and_never_native() {
    let text = workflow();
    assert!(!text.contains("native"));
    for target in ["x86_64-unknown-linux-gnu", "x86_64-pc-windows-msvc"] {
        for level in ["x86-64-v3", "x86-64-v4"] {
            let entry = format!(
                "- target: {target}\n            os: {}\n            shared: {}\n            static: {}\n{}            level: {level}\n            rustflags: -C target-cpu={level} -C target-feature=-fma\n",
                if target.contains("windows") {
                    "windows-2025"
                } else {
                    "ubuntu-24.04"
                },
                if target.contains("windows") {
                    "dll"
                } else {
                    "so"
                },
                if target.contains("windows") {
                    "lib"
                } else {
                    "a"
                },
                if target.contains("windows") {
                    "            vs_arch: x64\n"
                } else {
                    ""
                },
            );
            assert!(text.contains(&entry), "{target} {level}");
        }
    }
    assert_eq!(text.matches("target-cpu=").count(), 4);
    assert!(text.contains("RUSTFLAGS: ${{ matrix.rustflags }}"));
    assert!(text.contains("package=\"${package}-${LEVEL}\""));
}

#[test]
fn level_archives_are_replayed_before_packing() {
    let text = workflow();
    let replay = text.find("Replay the fixtures").unwrap();
    let pack = text.find("- name: Pack with stable").unwrap();
    assert!(replay < pack);
    assert!(text.contains("built, not run"));
    assert!(text.contains("mkdir -p notes"));
}
