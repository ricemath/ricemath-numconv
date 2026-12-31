// Focused fresh-oracle checks. Build the C shared library and wasm target first.
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { cpSync, mkdtempSync, copyFileSync, readFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";

const root = fileURLToPath(new URL("../../", import.meta.url));
const profile = process.env.NUMCONV_FRESH_PROFILE ?? "debug";

test("Go fresh oracle replay", () => {
  const output = execFileSync(
    "go",
    ["test", "-count=1", "-run", "^TestFreshOracleRows$", "."],
    {
      cwd: join(root, "go"),
      encoding: "utf8",
      timeout: 55000,
    },
  );
  assert.match(output, /^ok\s/m);
});

test("Python fresh oracle replay and binding error mapping", () => {
  const directory = mkdtempSync(join(tmpdir(), "numconv-fresh-"));
  const packagePath = join(directory, "pyrmathnumconv");
  cpSync(join(root, "python/pyrmathnumconv"), packagePath, { recursive: true });
  const library =
    process.platform === "darwin"
      ? "libricemath_numconv_capi.dylib"
      : process.platform === "win32"
        ? "ricemath_numconv_capi.dll"
        : "libricemath_numconv_capi.so";
  copyFileSync(
    join(root, "target", profile, library),
    join(packagePath, library),
  );
  execFileSync(
    "python3",
    [
      "-c",
      [
        "import sys, unittest",
        "sys.path.insert(0, sys.argv[1])",
        "suite = unittest.defaultTestLoader.discover(sys.argv[2], pattern='test_binding_gaps.py')",
        "result = unittest.TextTestRunner(verbosity=2).run(suite)",
        "sys.exit(not result.wasSuccessful())",
      ].join("\n"),
      directory,
      join(root, "python/tests"),
    ],
    {
      cwd: root,
      encoding: "utf8",
      timeout: 55000,
      stdio: "pipe",
    },
  );
});

test("wasm fresh oracle and fixture replay", () => {
  const output = execFileSync(
    "node",
    [
      "wasm/js/test/replay.mjs",
      `target/wasm32-unknown-unknown/${profile}/ricemath_numconv_wasm.wasm`,
    ],
    { cwd: root, encoding: "utf8", timeout: 55000 },
  );
  assert.match(output, /fresh fraction rows/);
});

test("fresh replay rejects a wrong result and a missing function group", () => {
  const fresh = new URL("../../wasm/js/test/fresh.mjs", import.meta.url);
  const moduleURL = new URL("../index.js", fresh).href;
  const wasm = join(
    root,
    `target/wasm32-unknown-unknown/${profile}/ricemath_numconv_wasm.wasm`,
  );
  const original = readFileSync(fresh, "utf8")
    .replace('"../index.js"', JSON.stringify(moduleURL))
    .replace(
      'new URL(".", import.meta.url)',
      `new URL(${JSON.stringify(new URL(".", fresh).href)})`,
    );
  const mutations = [
    [
      "const got = numconv[method](...values);",
      'const got = name === "write_fraction" ? "wrong result" : numconv[method](...values);',
      /write_fraction/,
    ],
    [
      "for (const [name, args, want] of rows) {",
      'for (const [name, args, want] of rows) { if (name === "write_fraction") continue;',
      /write_fraction: 0 rows; need 50/,
    ],
  ];
  for (const [before, after, expected] of mutations) {
    assert.ok(original.includes(before), "mutation target must exist");
    const changed = original.replace(before, after);
    const source = `import * as nc from ${JSON.stringify(moduleURL)};
      import { readFileSync } from "node:fs";
      nc.initSync(readFileSync(${JSON.stringify(wasm)}));
      await import(${JSON.stringify(`data:text/javascript;base64,${Buffer.from(changed).toString("base64")}`)});`;
    const result = spawnSync("node", ["--input-type=module", "-e", source], {
      cwd: root,
      encoding: "utf8",
      timeout: 55000,
    });
    assert.equal(result.error, undefined);
    assert.equal(result.status, 1);
    assert.match(result.stderr, expected);
  }
});
