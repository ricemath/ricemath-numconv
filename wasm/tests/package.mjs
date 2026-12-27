// Package test: npm pack, offline install of the tarball, then load and call the package.
// Run it after wasm/build-npm.sh: node --test wasm/tests/package.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, readdirSync, existsSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const pkgDir = resolve(new URL("../js", import.meta.url).pathname);

test("the package files exist", () => {
  for (const f of ["index.js", "index.d.ts", "numconv.wasm", "LICENSE-MIT", "LICENSE-APACHE", "NOTICE"]) {
    assert.ok(existsSync(join(pkgDir, f)), `${f} is missing: run wasm/build-npm.sh`);
  }
});

test("the packed package installs offline and works", async () => {
  const out = mkdtempSync(join(tmpdir(), "numconv-pack-"));
  execFileSync("npm", ["pack", "--pack-destination", out, "--silent"], { cwd: pkgDir });
  const tarball = readdirSync(out)[0];
  const app = mkdtempSync(join(tmpdir(), "numconv-app-"));
  writeFileSync(join(app, "package.json"), '{"name":"t","private":true,"type":"module"}');
  execFileSync("npm", ["install", "--offline", "--no-audit", "--no-fund", join(out, tarball)], {
    cwd: app,
  });
  const root = join(app, "node_modules/@ricemath/numconv");
  const mod = await import(join(root, "index.js"));
  mod.initSync(readFileSync(join(root, "numconv.wasm")));
  assert.equal(mod.writeRoman(4), "IV");
  assert.equal(mod.parseRoman("XIV"), 14);
});
