#![cfg(unix)]

//! Test of `require_tools` in `tools/gate_tools.sh`: a `PATH` that lacks a tool fails and names it.

// The crate package has no tools/ folder: the test then prints a message and passes.

#[cfg(unix)]
use std::fs;
#[cfg(unix)]
use std::os::unix::fs::PermissionsExt;
#[cfg(unix)]
use std::path::{Path, PathBuf};
#[cfg(unix)]
use std::process::{Command, Output};

fn script() -> Option<PathBuf> {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("tools/gate_tools.sh");
    if path.is_file() {
        Some(path)
    } else {
        println!("gate_tools: tools/gate_tools.sh not found here, test skipped");
        None
    }
}

/// Runs `require_tools ARGS` with a PATH that holds only the tools in `present`.
#[cfg(unix)]
fn run(name: &str, present: &[&str], args: &str) -> Option<Output> {
    let script = script()?;
    let bin = std::env::temp_dir().join(format!("gate-tools-{name}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&bin);
    fs::create_dir_all(&bin).expect("bin folder");
    for tool in present {
        let path = bin.join(tool);
        fs::write(&path, "#!/bin/sh\n").expect("write tool");
        fs::set_permissions(&path, fs::Permissions::from_mode(0o755)).expect("chmod tool");
    }
    let program = format!(". '{}'; require_tools {args}", script.display());
    let output = Command::new("/bin/bash")
        .args(["-c", &program])
        .env("PATH", &bin)
        .output()
        .expect("bash runs");
    let _ = fs::remove_dir_all(&bin);
    Some(output)
}

#[cfg(unix)]
#[test]
fn missing_tool_fails_and_is_named() {
    let Some(out) = run("one", &["alpha", "gamma"], "alpha beta gamma") else {
        return;
    };
    assert_eq!(out.status.code(), Some(1));
    let err = String::from_utf8_lossy(&out.stderr);
    assert!(err.contains("MISSING TOOL: beta"), "stderr: {err}");
    assert!(!err.contains("MISSING TOOL: alpha"), "stderr: {err}");
}

#[cfg(unix)]
#[test]
fn all_missing_tools_are_named_at_one_time() {
    let Some(out) = run(
        "many",
        &["alpha"],
        "alpha beta gamma dir:/nonexistent-gate-dir",
    ) else {
        return;
    };
    assert_eq!(out.status.code(), Some(1));
    let err = String::from_utf8_lossy(&out.stderr);
    for name in ["beta", "gamma", "/nonexistent-gate-dir"] {
        assert!(
            err.contains(&format!("MISSING TOOL: {name}")),
            "stderr: {err}"
        );
    }
}

#[cfg(unix)]
#[test]
fn present_tools_pass() {
    let Some(out) = run("none", &["alpha", "beta"], "alpha beta") else {
        return;
    };
    assert_eq!(out.status.code(), Some(0));
}
