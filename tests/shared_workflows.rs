//! Shared workflow and offline wheel regression checks.

use std::process::Command;

#[cfg(test)]
fn python() -> Option<&'static str> {
    for executable in ["python3", "python"] {
        if Command::new(executable)
            .args([
                "-I",
                "-c",
                "import sys; sys.exit(sys.version_info < (3, 10))",
            ])
            .status()
            .is_ok_and(|status| status.success())
        {
            return Some(executable);
        }
    }
    eprintln!("SKIPPED: Python 3.10 or later is required for repository wheel tests");
    None
}

#[cfg(test)]
fn wheel_case(case: &str) {
    let Some(executable) = python() else { return };
    let result = Command::new(executable)
        .args(["-I", "-c", WHEEL_CHECK, env!("CARGO_MANIFEST_DIR"), case])
        .output()
        .unwrap();
    assert!(
        result.status.success(),
        "{}\n{}",
        String::from_utf8_lossy(&result.stdout),
        String::from_utf8_lossy(&result.stderr)
    );
}

const WHEEL_CHECK: &str = r#"
import importlib.util
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

source = Path(sys.argv[1])
case = sys.argv[2]
with tempfile.TemporaryDirectory() as directory:
    root = Path(directory) / 'project'
    root.mkdir()
    shutil.copy(source / 'Cargo.toml', root)
    shutil.copytree(source / 'python', root / 'python',
                    ignore=shutil.ignore_patterns('__pycache__', '_lib'))
    spec = importlib.util.spec_from_file_location('backend', root / 'python/build_backend.py')
    backend = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(backend)
    name = backend.library_name()
    staged = root / 'python/pyrmathnumconv/_lib' / name
    local = root / 'target/release' / name
    if case == 'missing':
        try:
            backend.build_wheel(str(root / 'wheels'))
        except RuntimeError as error:
            assert str(error) == ('build the C library first: '
                'cargo build --offline --locked --release -p ricemath-numconv-capi')
        else:
            raise AssertionError('missing library must fail')
    else:
        selected = local if case == 'fallback' else staged
        selected.parent.mkdir(parents=True)
        if case == 'isolated':
            built = Path(directory) / 'build'
            subprocess.run(['cargo', 'build', '--offline', '--locked', '--release',
                            '-p', 'ricemath-numconv-capi', '--target-dir', str(built)],
                           cwd=source, check=True, timeout=45)
            shutil.copy(built / 'release' / name, selected)
            shutil.rmtree(built)
        else:
            selected.write_bytes(b'selected library')
            if case == 'precedence':
                local.parent.mkdir(parents=True)
                local.write_bytes(b'wrong library')
        filename = backend.build_wheel(str(root / 'wheels'))
        with zipfile.ZipFile(root / 'wheels' / filename) as wheel:
            libraries = [entry for entry in wheel.namelist()
                         if entry.endswith(('.so', '.dylib', '.dll'))]
            assert libraries == ['pyrmathnumconv/' + name], libraries
            assert wheel.read(libraries[0]) == selected.read_bytes()
            if case == 'isolated':
                empty = Path(directory) / 'empty'
                empty.mkdir()
                wheel.extractall(empty)
        if case == 'isolated':
            shutil.rmtree(root)
            environment = {key: value for key, value in os.environ.items()
                           if key not in {'PYTHONPATH', 'LD_LIBRARY_PATH',
                                          'DYLD_LIBRARY_PATH'}}
            subprocess.run([sys.executable, '-I', '-c',
                "import sys; sys.path.insert(0, sys.argv[1]); "
                "import pyrmathnumconv as nc; assert nc.write_roman(4) == 'IV'",
                str(empty)], cwd=empty, env=environment, check=True, timeout=10)
"#;

#[test]
fn staged_library_used_when_target_release_has_none() {
    wheel_case("staged");
}

#[test]
fn target_release_used_without_staged_library() {
    wheel_case("fallback");
}

#[test]
fn staged_library_takes_precedence() {
    wheel_case("precedence");
}

#[test]
fn present_error_when_no_library() {
    wheel_case("missing");
}

#[test]
fn wheel_from_staged_copy_holds_one_library_and_calls_one_function() {
    wheel_case("isolated");
}

#[test]
fn release_and_wheel_workflows_call_shared_workflows() {
    let release = include_str!("../.github/workflows/release-ci.yml");
    let wheels = include_str!("../.github/workflows/wheels.yml");
    for (text, workflow) in [(release, "platform-tests"), (wheels, "platform-wheels")] {
        assert!(text.contains(&format!("uses: ./.github/workflows/{workflow}.yml")));
        let tags = if workflow == "platform-wheels" {
            "tags: ['py-v*']"
        } else {
            "tags: ['v*']"
        };
        assert!(text.contains(tags));
        assert!(text.contains("workflow_dispatch:"));
        assert!(text.contains("c-library-package: ricemath-numconv-capi"));
    }
    assert!(release.contains("crate-name: ricemath-numconv"));
    assert!(release.contains("wasm-package: ricemath-numconv-wasm"));
    for input in [
        "python-package: pyrmathnumconv",
        "package-kind: ctypes",
        "library-stem: ricemath_numconv_capi",
        "c-library-dir: capi",
        "test-command: python -I -m unittest discover -s python/tests -v",
    ] {
        assert!(wheels.contains(input), "missing {input}");
    }
    let publish = wheels.split("  publish:").nth(1).unwrap();
    assert!(publish.contains("needs: platform-wheels"));
    assert!(publish.contains("environment: pypi"));
    assert!(publish.contains("id-token: write"));
    assert!(publish.contains("if: startsWith(github.ref, 'refs/tags/py-v')"));
    assert!(!wheels.contains("tags: ['v*']"));
}

#[test]
fn text_files_use_lf_and_libraries_are_binary() {
    let attributes = include_str!("../.gitattributes");
    assert!(attributes.lines().any(|line| line == "* text=auto eol=lf"));
    for extension in ["so", "dylib", "dll", "whl", "png"] {
        assert!(attributes.contains(&format!("*.{extension} binary")));
    }
    let Ok(output) = Command::new("git")
        .args(["check-attr", "eol", "--", "python/build_backend.py"])
        .current_dir(env!("CARGO_MANIFEST_DIR"))
        .output()
    else {
        eprintln!("SKIPPED: git is required to check repository checkout attributes");
        return;
    };
    assert!(output.status.success());
    assert!(String::from_utf8_lossy(&output.stdout).contains("eol: lf"));
}

#[test]
fn maven_workflow_uses_pinned_actions_and_tag_only_publication() {
    let text = std::fs::read_to_string(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/.github/workflows/maven.yml"
    ))
    .unwrap();
    assert!(text.contains("tags: ['v*']"));
    assert!(text.contains("workflow_dispatch:"));
    assert!(
        text.contains("if: github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')")
    );
    assert!(text.contains("environment: maven-central"));
    let publisher = include_str!("../java/tools/publish.py");
    assert!(publisher.contains("Maven Central secrets are not set"));
    assert!(publisher.contains("already on Maven Central"));
    for line in text.lines().filter(|line| line.contains("uses:")) {
        assert!(!line.contains("uses: ricemath/"));
        let (_, revision) = line.split_once('@').unwrap();
        let pin = revision.split_whitespace().next().unwrap();
        assert_eq!(pin.len(), 40);
        assert!(pin.bytes().all(|byte| byte.is_ascii_hexdigit()));
    }
    let c_release = include_str!("../.github/workflows/c-release.yml");
    for line in c_release.lines().filter(|line| line.contains("- target:")) {
        assert!(text.contains(line.trim()), "missing {line}");
    }
}

#[test]
fn every_uses_line_is_local_or_pinned_to_a_full_commit_id() {
    let directory = concat!(env!("CARGO_MANIFEST_DIR"), "/.github/workflows");
    let mut seen = 0;
    for entry in std::fs::read_dir(directory).unwrap() {
        let path = entry.unwrap().path();
        if path.extension().is_none_or(|extension| extension != "yml") {
            continue;
        }
        let text = std::fs::read_to_string(&path).unwrap();
        for line in text.lines() {
            let Some(target) = line
                .trim_start()
                .trim_start_matches("- ")
                .strip_prefix("uses:")
            else {
                continue;
            };
            let target = target.split_whitespace().next().unwrap_or("");
            seen += 1;
            assert!(!target.contains("ricemath"), "{}: {line}", path.display());
            if target.starts_with("./") {
                continue;
            }
            let pin = target.split_once('@').map_or("", |(_, pin)| pin);
            assert!(
                pin.len() == 40 && pin.bytes().all(|byte| byte.is_ascii_hexdigit()),
                "{}: {line}",
                path.display()
            );
        }
    }
    assert!(seen > 0);
}
