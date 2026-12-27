//! On Linux the shared library names itself: its SONAME is the short name, so a program
//! linked with the full path of the file needs only the short name.
#![cfg(target_os = "linux")]

use std::path::{Path, PathBuf};
use std::process::Command;

const LIB: &str = "libricemath_numconv_capi.so";

fn shared_library() -> PathBuf {
    let target = std::env::var_os("CARGO_TARGET_DIR")
        .map(PathBuf::from)
        .unwrap_or_else(|| Path::new(env!("CARGO_MANIFEST_DIR")).join("../target"));
    for profile in ["release", "debug"] {
        let path = target.join(profile).join(LIB);
        if path.is_file() {
            return path;
        }
    }
    panic!("build the shared library first: cargo build -p ricemath-numconv-capi");
}

fn dynamic_section(path: &Path) -> String {
    let out = Command::new("readelf")
        .arg("-d")
        .arg(path)
        .output()
        .expect("run readelf");
    assert!(out.status.success(), "readelf failed on {}", path.display());
    String::from_utf8_lossy(&out.stdout).into_owned()
}

fn needed(section: &str) -> Vec<String> {
    section
        .lines()
        .filter(|line| line.contains("(NEEDED)"))
        .filter_map(|line| line.split('[').nth(1)?.split(']').next())
        .map(str::to_owned)
        .collect()
}

#[test]
fn soname_is_the_short_name() {
    let section = dynamic_section(&shared_library());
    let soname: Vec<&str> = section
        .lines()
        .filter(|line| line.contains("(SONAME)"))
        .collect();
    assert_eq!(soname.len(), 1, "{section}");
    assert!(
        soname[0].contains(&format!("Library soname: [{LIB}]")),
        "{}",
        soname[0]
    );
}

#[test]
fn program_linked_by_full_path_needs_only_the_short_name() {
    let lib = shared_library();
    let dir = std::env::temp_dir().join(format!("numconv-soname-{}", std::process::id()));
    std::fs::create_dir_all(&dir).expect("create temp folder");
    let src = dir.join("main.c");
    std::fs::write(&src, "int main(void) { return 0; }\n").expect("write source");
    let exe = dir.join("main");
    let status = Command::new("cc")
        .arg(&src)
        .arg("-Wl,--no-as-needed")
        .arg(&lib)
        .args(["-lm", "-ldl", "-lpthread", "-o"])
        .arg(&exe)
        .status()
        .expect("run cc");
    assert!(status.success(), "cc failed");
    let needed = needed(&dynamic_section(&exe));
    let _ = std::fs::remove_dir_all(&dir);
    assert!(needed.iter().any(|n| n == LIB), "{needed:?}");
    assert!(needed.iter().all(|n| !n.contains('/')), "{needed:?}");
}
