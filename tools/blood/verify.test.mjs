/** Native boundary and fresh-run rejection tests. Each case uses a small copy. */
import { test } from "node:test";
import assert from "node:assert/strict";
import { cpSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync, rmSync } from "node:fs";
import { resolve } from "node:path";
import { spawnSync } from "node:child_process";
import { checkSummary, packageFaults, tokens, exactCoverageFaults } from "./verify.mjs";

const root = resolve(".");

test("fresh test summary requires every positive count and rejects cache", () => {
  const good = "picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0";
  assert.equal(checkSummary(good, 4), true);
  for (const bad of ["", `${good} cached=4`, `${good}\n${good}`, good.replace("executed=4", "executed=0"), good.replace("passed=4", "passed=3"), good.replace("picked=4", "picked=3"), good.replace("failed=0", "failed=1"), good.replace("skipped=0", "skipped=1"), good.replace("refused=0", "refused=1")]) {
    assert.equal(checkSummary(bad, 4), false);
  }
  assert.equal(checkSummary("picked=0 executed=0 passed=0 failed=0 skipped=0 refused=0", 0), false);
});

test("tokenizer distinguishes comments and quoted data from code", () => {
  assert.deepEqual(tokens('extern // hidden\n"// extern" r#"extern"#'), ["extern", '"// extern"', 'r#"extern"#']);
});

test("clean package passes and each native boundary violation names its file", () => {
  assert.deepEqual(packageFaults(root), []);
  mkdirSync("target/blood-enforcement", { recursive: true });
  const temporary = mkdtempSync(resolve("target/blood-enforcement/case-"));
  try {
    cpSync("blood", `${temporary}/blood`, { recursive: true, filter: (path) => !path.split("/").includes(".blood") });
    cpSync("Cargo.toml", `${temporary}/Cargo.toml`);
    mkdirSync(`${temporary}/tools/gate.d`, { recursive: true });
    cpSync("tools/gate.d/65-blood.sh", `${temporary}/tools/gate.d/65-blood.sh`);
    assert.deepEqual(packageFaults(temporary), []);
    const cases = [
      ["tools/gate.d/65-blood.sh", (text) => `${text}\nexport LD_LIBRARY_PATH=target/release\n`],
      ["tools/gate.d/65-blood.sh", (text) => `${text}\ncargo build -p ricemath-numconv-capi\n`],
      ["blood/check/package.blood", (text) => text.replace("Package {", "Package { ffi: []")],
      ["blood/check/main.blood", (text) => `${text}\nextern fn foreign()\n`],
      ["blood/example/main.blood", (text) => `${text}\nextern service Foreign {}\n`],
      ["blood/example/package.blood", (text) => text.replace("Package {", "Package { ffi: []")],
      ["blood/bench/radix.blood", (text) => `${text}\nextern fn foreign()\n`],
      ["blood/bench/package.blood", (text) => text.replace("Package {", "Package { ffi: []")],
      ["blood/numconv/roman.blood", (text) => `${text}\nextern fn foreign()\n`],
      ["tools/gate.d/65-blood.sh", (text) => `${text}\nld target/native.a\n`],
      ["blood/numconv/words.blood", (text) => `${text}\nfn bad() { std.math.sin(1.0) }\n`],
      ["blood/numconv/words_tests.blood", (text) => `${text}\nfn bad() { std.math.exp(1.0) }\n`],
      ["blood/numconv/words.blood", (text) => `${text}\nfn bad() needs { std.sys.Fs } {}\n`],
      ["blood/numconv/package.blood", (text) => text.replace("caps: []", "caps: [.Fs]")],
      ["blood/numconv/package.blood", (text) => text.replace(", caps: []", "")],
      ["blood/numconv/package.blood", (text) => text.replace("caps: []", "caps: [], deps: []")],
      ["blood/numconv/package.blood", (text) => text.replace("caps: []", "caps: [], test_deps: []")],
      ["blood/numconv/package.blood", (text) => text.replace('"0.1.0"', '"9.9.9"')],
      ["blood/workspace.blood", (text) => text.replace(', toolchain: "0.0.25"', "")],
      ["blood/workspace.blood", (text) => text.replace('"0.0.25"', '"0.0.24"')],
    ];
    for (const [name, mutate] of cases) {
      const path = `${temporary}/${name}`;
      const original = readFileSync(path, "utf8");
      writeFileSync(path, mutate(original));
      assert.ok(packageFaults(temporary).some((fault) => fault.startsWith(`${name}:`)), name);
      writeFileSync(path, original);
    }
    const source = `${temporary}/blood/numconv/words.blood`;
    writeFileSync(source, `${readFileSync(source, "utf8")}\n// extern std.sys.Fs sin(1)\npriv const COMMENT: str = "extern std.sys.Fs sin("\n`);
    assert.deepEqual(packageFaults(temporary), []);
  } finally {
    rmSync(temporary, { recursive: true, force: true });
  }
});

test("missing compiler fails before any pass or skip", () => {
  const result = spawnSync("/bin/bash", ["tools/gate.d/65-blood.sh"], { encoding: "utf8", env: { ...process.env, PATH: "/nonexistent" } });
  assert.equal(result.status, 1);
  assert.match(result.stdout, /ERROR: the tool blood is missing/);
  assert.doesNotMatch(result.stdout, /\b(?:pass|skip)/i);
});

test("Blood scope mapping, step title and compiler version are enforced", () => {
  const scope = readFileSync("tools/gate_scope.py", "utf8");
  assert.ok(scope.includes('"blood": (r"Blood", ("blood/",), ("blood",)),'));
  const step = readFileSync("tools/gate.d/65-blood.sh", "utf8");
  assert.match(step, /^step "Blood/m);
  for (const [version, status] of [["blood 0.0.25 (store vintage #test)\n", 0], ["blood 0.0.24\n", 1], ["blood 0.0.250\n", 1]]) {
    const result = spawnSync(process.execPath, ["tools/blood/verify.mjs", "version"], { input: version, encoding: "utf8" });
    assert.equal(result.status, status);
  }
});

test("exact fraction replay covers every public function or documented omission", () => {
  const source = readFileSync("src/fraction/exact.rs", "utf8") + "\n" + readFileSync("src/fraction/generated/exact.rs", "utf8");
  const replay = readFileSync("blood/check/exact.blood", "utf8");
  const port = readFileSync("blood/numconv/exact.blood", "utf8");
  for (const [, name] of source.matchAll(/^pub fn (\w+)/gm)) {
    if (name.endsWith("_ratio") || port.includes(`// Not ported: ${name}:`)) continue;
    assert.match(replay, new RegExp(`"${name}"`), name);
  }
});


test("exact coverage rejects missing cases and unknown native names", () => {
  const source = readFileSync("src/fraction/exact.rs", "utf8") + "\n" + readFileSync("src/fraction/generated/exact.rs", "utf8");
  const names = [...source.matchAll(/^pub fn (\w+)/gm)].map((match) => match[1])
    .filter((name) => !name.endsWith("_u") && !name.endsWith("_ratio"));
  const table = names.flatMap((name) => Array.from({ length: 3 }, (_, i) => `${name}\t${i}\tvalue\n`)).join("");
  assert.deepEqual(exactCoverageFaults(root, table), []);
  for (const name of names) {
    const absent = table.split("\n").filter((line) => !line.startsWith(`${name}\t`)).join("\n");
    assert.ok(exactCoverageFaults(root, absent).some((fault) => fault.startsWith(`${name}:`)));
  }
  assert.ok(exactCoverageFaults(root, `${table}unknown\t0\tvalue\n`).some((fault) => fault.startsWith("unknown:")));
});


test("embedded exact inputs contain every applicable fixture input", () => {
  const source = readFileSync("examples/blood_table/exact.rs", "utf8").split("/// Parse one embedded")[0];
  const cases = new Map([...source.matchAll(/\(\s*"(\w+)",\s*("(?:\\.|[^"\\])*")\s*,?\s*\)/g)]
    .map(([, name, text]) => [name, new Set(JSON.parse(text).split("\n"))]));
  assert.equal(cases.size, 18);
  for (const line of readFileSync("tests/fixtures/fraction.tsv", "utf8").trimEnd().split("\n").slice(2)) {
    const [name, input] = line.split("\t");
    const args = input.split(";");
    if (["float_to_fraction_exact", "best_fraction", "nearest_fraction_of", "nearest_fraction_error", "write_feet_inches"].includes(name)) {
      const bits = Buffer.alloc(8);
      bits.writeDoubleBE(Number(args[0]));
      args[0] = bits.toString("hex");
    }
    if (["write_mixed", "write_feet_inches", "fraction_to_decimal_text"].includes(name)) args.push("300");
    assert.ok(cases.get(name)?.has(args.join("\t")), `${name}: ${input}`);
  }
});
