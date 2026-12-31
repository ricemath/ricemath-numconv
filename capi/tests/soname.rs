//! On Linux the shared library names itself: its SONAME is the short name, so a program
//! linked with the full path of the file needs only the short name.
#![cfg(target_os = "linux")]

use std::path::{Path, PathBuf};
use std::process::Command;

const LIB: &str = "libricemath_numconv_capi.so";

fn shared_library() -> Option<PathBuf> {
    let target = std::env::var_os("CARGO_TARGET_DIR").map_or_else(
        || Path::new(env!("CARGO_MANIFEST_DIR")).join("../target"),
        PathBuf::from,
    );
    let triple = option_env!("TARGET");
    let mut roots = vec![target.clone()];
    if let Some(triple) = triple {
        roots.push(target.join(triple));
    }
    roots.push(Path::new(env!("CARGO_MANIFEST_DIR")).join("../release"));
    ["release", "debug"]
        .iter()
        .flat_map(|profile| roots.iter().map(move |root| root.join(profile).join(LIB)))
        .chain(roots.iter().map(|root| root.join(LIB)))
        .find(|path| path.is_file())
}

fn can_skip_missing_library() -> bool {
    cfg!(target_env = "musl")
        || option_env!("TARGET").is_some_and(|target| {
            let host = option_env!("HOST").unwrap_or("");
            target != host
        })
}

fn dynamic_section(path: &Path) -> String {
    match Command::new("readelf").arg("-d").arg(path).output() {
        Ok(out) => String::from_utf8_lossy(&out.stdout).into_owned(),
        Err(_) => String::new(),
    }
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
    let lib = shared_library();
    let Some(lib) = lib else {
        if can_skip_missing_library() {
            println!("shared C library not found; skipping SONAME check on this target");
            return;
        }
        panic!("build the shared library first: cargo build -p ricemath-numconv-capi");
    };
    let section = dynamic_section(&lib);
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
    let Some(lib) = lib else {
        if can_skip_missing_library() {
            println!("shared C library not found; skipping SONAME check on this target");
            return;
        }
        panic!("build the shared library first: cargo build -p ricemath-numconv-capi");
    };
    let dir = std::env::temp_dir().join(format!("numconv-soname-{}", std::process::id()));
    let made = std::fs::create_dir_all(&dir).is_ok();
    assert!(made, "create temp folder {}", dir.display());
    let src = dir.join("main.c");
    let written = std::fs::write(&src, "int main(void) { return 0; }\n").is_ok();
    assert!(written, "write {}", src.display());
    let exe = dir.join("main");
    let linked = Command::new("cc")
        .arg(&src)
        .arg("-Wl,--no-as-needed")
        .arg(&lib)
        .args(["-lm", "-ldl", "-lpthread", "-o"])
        .arg(&exe)
        .status()
        .is_ok_and(|status| status.success());
    assert!(linked, "cc failed");
    let needed = needed(&dynamic_section(&exe));
    let _ = std::fs::remove_dir_all(&dir);
    assert!(needed.iter().any(|n| n == LIB), "{needed:?}");
    assert!(needed.iter().all(|n| !n.contains('/')), "{needed:?}");
}
