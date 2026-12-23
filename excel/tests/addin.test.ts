import assert from "node:assert/strict";
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const repo = fileURLToPath(new URL("../..", import.meta.url));
const tool = join(repo, "excel", "tools", "addin.mjs");

interface Result {
  readonly status: number | null;
  readonly stderr: string;
}

function run(root: string, ...args: string[]): Result {
  const r = spawnSync("node", [tool, ...args, "--root", root], { encoding: "utf8" });
  return { status: r.status, stderr: r.stderr };
}

/** Copies the add-in files that the tool reads to a temporary root. */
function scratch(): string {
  const dir = mkdtempSync(join(tmpdir(), "addin-"));
  for (const part of ["src", "generated", "manifest.xml", "package.json"]) {
    cpSync(join(repo, "excel", part), join(dir, "excel", part), { recursive: true });
  }
  return dir;
}

function edit(path: string, from: string, to: string): void {
  const text = readFileSync(path, "utf8");
  assert.ok(text.includes(from), "text to edit is missing: " + from);
  writeFileSync(path, text.replace(from, to));
}

interface Metadata {
  readonly functions: readonly { readonly id: string }[];
}

await test("functions.json is current and holds 12 functions", (): void => {
  assert.equal(run(repo, "functions-json", "--check").status, 0);
  const meta = JSON.parse(
    readFileSync(join(repo, "excel", "generated", "functions.json"), "utf8"),
  ) as Metadata;
  assert.equal(meta.functions.length, 12);
});

await test("a changed @param makes --check fail and name the function", (): void => {
  const dir = scratch();
  try {
    edit(
      join(dir, "excel", "src", "functions.ts"),
      "Base, whole number from 2 to 36.",
      "Other text.",
    );
    const r = run(dir, "functions-json", "--check");
    assert.equal(r.status, 1);
    assert.match(r.stderr, /function \w+/);
    assert.doesNotMatch(r.stderr, /function unknown/);
  } finally {
    rmSync(dir, { recursive: true });
  }
});

await test("a @param without text fails and names the function", (): void => {
  const dir = scratch();
  try {
    edit(
      join(dir, "excel", "src", "functions.ts"),
      '@param text English cardinal name, such as "forty-two".',
      "@param text",
    );
    const r = run(dir, "functions-json");
    assert.equal(r.status, 1);
    assert.match(r.stderr, /PARSE_CARDINAL/);
  } finally {
    rmSync(dir, { recursive: true });
  }
});

await test("check-manifest passes on the manifest", (): void => {
  assert.equal(run(repo, "check-manifest").status, 0);
});

await test("a wrong namespace or a missing resource fails check-manifest", (): void => {
  let dir = scratch();
  try {
    edit(join(dir, "excel", "manifest.xml"), 'DefaultValue="NUMCONV"', 'DefaultValue="OTHER"');
    const r = run(dir, "check-manifest");
    assert.equal(r.status, 1);
    assert.match(r.stderr, /namespace/);
  } finally {
    rmSync(dir, { recursive: true });
  }
  dir = scratch();
  try {
    edit(join(dir, "excel", "manifest.xml"), "excel/src/register.js", "excel/src/missing.js");
    const r = run(dir, "check-manifest");
    assert.equal(r.status, 1);
    assert.match(r.stderr, /missing\.js/);
  } finally {
    rmSync(dir, { recursive: true });
  }
});

await test("the map of register.ts holds every id of functions.json and no other", (): void => {
  const meta = JSON.parse(
    readFileSync(join(repo, "excel", "generated", "functions.json"), "utf8"),
  ) as Metadata;
  const ids = meta.functions.map((f) => f.id).sort();
  const source = readFileSync(join(repo, "excel", "src", "register.ts"), "utf8");
  const keys = [...source.matchAll(/^ {2}([A-Z][A-Z_]*): fns\./gm)].map((m) => m[1] ?? "").sort();
  assert.deepEqual(keys, ids);
});
