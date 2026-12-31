// Run the Python binding suite through the focused test launcher.
import { spawnSync } from "node:child_process";
import { test } from "node:test";
import assert from "node:assert/strict";

test("Python wheel fixtures and number forms", () => {
  const build = spawnSync("python3", ["-I", "python/build_backend.py", "target/python-wheel"], { encoding: "utf8" });
  assert.equal(build.status, 0, build.stderr);
  const wheel = `target/python-wheel/${build.stdout.trim()}`;
  const run = spawnSync("python3", ["-I", "python/tests/run_tests.py", wheel], { encoding: "utf8" });
  assert.equal(run.status, 0, run.stdout + run.stderr);
  process.stdout.write(run.stderr);
});
