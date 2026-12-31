// Focused fresh-oracle checks. Build the C shared library and wasm target first.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { cpSync, mkdtempSync, copyFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";

const root = fileURLToPath(new URL("../../", import.meta.url));

test("Go fresh oracle replay", () => {
  const output = execFileSync("go", ["test", "-count=1", "-run", "^TestFreshOracleRows$", "."], {
    cwd: join(root, "go"),
    encoding: "utf8",
    timeout: 55000,
  });
  assert.match(output, /^ok\s/m);
});

test("Python fresh oracle replay and binding error mapping", () => {
  const directory = mkdtempSync(join(tmpdir(), "numconv-fresh-"));
  const packagePath = join(directory, "pyrmathnumconv");
  cpSync(join(root, "python/pyrmathnumconv"), packagePath, { recursive: true });
  const library = process.platform === "darwin"
    ? "libricemath_numconv_capi.dylib"
    : process.platform === "win32"
      ? "ricemath_numconv_capi.dll"
      : "libricemath_numconv_capi.so";
  copyFileSync(join(root, "target/debug", library), join(packagePath, library));
  execFileSync("python3", ["-c", [
    "import sys, unittest",
    "sys.path.insert(0, sys.argv[1])",
    "suite = unittest.defaultTestLoader.discover(sys.argv[2], pattern='test_binding_gaps.py')",
    "result = unittest.TextTestRunner(verbosity=2).run(suite)",
    "sys.exit(not result.wasSuccessful())",
  ].join("\n"), directory, join(root, "python/tests")], {
    cwd: root,
    encoding: "utf8",
    timeout: 55000,
    stdio: "pipe",
  });
});

test("wasm fresh oracle and fixture replay", () => {
  const output = execFileSync("node", [
    "wasm/js/test/replay.mjs",
    "target/wasm32-unknown-unknown/debug/ricemath_numconv_wasm.wasm",
  ], { cwd: root, encoding: "utf8", timeout: 55000 });
  assert.match(output, /fresh fraction rows/);
});
