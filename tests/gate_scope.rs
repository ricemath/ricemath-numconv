//! Gate scope self-test: runs `python3 -I tools/gate_scope.py --self-test` and expects it to pass.

// Runs the self-test of tools/gate_scope.py, the program that leaves out the gate steps of the
// languages a review change does not touch. The crate package has no tools/ folder, so the test
// passes with a message when python3 or the program is not there.

use std::path::Path;
use std::process::Command;

#[test]
fn gate_scope_self_test_passes() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let script = root.join("tools/gate_scope.py");
    if !script.is_file() {
        println!("gate_scope: tools/gate_scope.py not found here, self-test skipped");
        return;
    }
    let output = match Command::new("python3")
        .args(["-I", "tools/gate_scope.py", "--self-test"])
        .current_dir(root)
        .output()
    {
        Ok(output) => output,
        Err(error) => {
            println!("gate_scope: python3 not available ({error}), self-test skipped");
            return;
        }
    };
    let text = String::from_utf8_lossy(&output.stdout);
    assert!(
        output.status.success(),
        "gate_scope self-test failed:\n{text}{}",
        String::from_utf8_lossy(&output.stderr)
    );
    println!("gate_scope self-test: {}", text.trim());
}
