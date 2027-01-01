// Reproduce the source checks and Roman mutation used by the independent review.
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";

const root = fileURLToPath(new URL("../../", import.meta.url));
const read = (path) => readFileSync(join(root, path), "utf8");
const specs = readdirSync(join(root, "spec")).filter((name) => name.endsWith(".yaml"));

test("original 26 spec signatures still match their source modules", () => {
  let count = 0;
  for (const file of specs) {
    const spec = read(`spec/${file}`);
    const source = spec.match(/^module: (.+)$/m)[1].split(/\s+/).map(read).join("\n");
    for (const match of spec.matchAll(/^  (pub fn .+)$/gm)) {
      // Measured forms were added after the original 26-function audit.
      if (/^pub fn \w+_u\(/.test(match[1])) continue;
      const signature = match[1].replace(/\s/g, "");
      const normalized = source.replace(/\s/g, "").replace(/,\)/g, ")");
      assert.ok(normalized.includes(`${signature}{`), match[1]);
      count += 1;
    }
  }
  assert.equal(count, 26);
});

test("spec validation references resolve to existing Rust tests", () => {
  let count = 0;
  for (const file of specs) {
    const spec = read(`spec/${file}`);
    for (const match of spec.matchAll(/what: "([^\n]+)"\n    test: (\S+)/g)) {
      const source = read(match[2]);
      const name = match[1].match(/\((\w+)\)/)?.[1];
      if (name) {
        assert.ok(source.includes(`fn ${name}(`), `${file}: ${name}`);
        count += 1;
      } else {
        assert.match(source, /#\[test\]/);
      }
    }
  }
  assert.equal(count, 29);
});

test("citation locators and README cover the original 26 functions", () => {
  const readme = read("README.md");
  let count = 0;
  for (const file of specs) {
    const spec = read(`spec/${file}`);
    assert.doesNotMatch(spec, /locator: "missing"/);
    for (const match of spec.matchAll(/^  pub fn (\w+)/gm)) {
      // Keep the same original scope as the signature check.
      if (match[1].endsWith("_u")) continue;
      assert.ok(readme.includes(match[1]), match[1]);
      count += 1;
    }
  }
  assert.equal(count, 26);
  assert.match(readme, /English/);
});

test("Go cgo parity and error tests pass through the C library", () => {
  const output = execFileSync("go", ["test", "-v", "-count=1", "./cgo"], {
    cwd: join(root, "go"),
    encoding: "utf8",
    timeout: 55000,
    env: { ...process.env, CGO_ENABLED: "1" },
  });
  assert.match(output, /^ok\s/m);
  for (const name of [
    "TestFreshOracleRowsThroughCgo",
    "TestFreshTableMissingGroupFails",
    "TestFreshTableWrongResultFails",
  ]) {
    assert.ok(output.includes(`--- PASS: ${name} (`), name);
  }
});

test("Roman fixture replay detects a changed table entry in a scratch copy", () => {
  const directory = mkdtempSync(join(root, "target/sverif-mutation-"));
  for (const folder of ["src", "tests/common", "tests/fixtures"]) {
    mkdirSync(join(directory, folder), { recursive: true });
  }
  for (const file of ["src/error.rs", "src/roman.rs", "tests/roman.rs", "tests/common/mod.rs", "tests/fixtures/values.tsv"]) {
    copyFileSync(join(root, file), join(directory, file));
  }
  writeFileSync(join(directory, "src/lib.rs"), 'extern crate core;\nmod error;\npub use error::Error;\npub mod roman;\n');
  const library = join(directory, "libricemath_numconv.rlib");
  const binary = join(directory, "roman-test");
  const build = () => {
    execFileSync("rustc", ["--edition=2024", "--crate-name", "ricemath_numconv", "--crate-type=rlib", join(directory, "src/lib.rs"), "-o", library], { timeout: 20000 });
    execFileSync("rustc", ["--edition=2024", "--test", join(directory, "tests/roman.rs"), "--extern", `ricemath_numconv=${library}`, "-o", binary], { timeout: 20000 });
  };
  const run = () => spawnSync(binary, ["every_numeral_replays_in_both_directions", "--exact"], { encoding: "utf8", timeout: 10000 });
  build();
  const unchanged = run();
  assert.equal(unchanged.error, undefined);
  assert.equal(unchanged.status, 0, unchanged.stdout);
  const original = read("src/roman.rs");
  assert.ok(original.includes('(4, "IV")'));
  writeFileSync(join(directory, "src/roman.rs"), original.replace('(4, "IV")', '(4, "VI")'));
  build();
  const changed = run();
  assert.equal(changed.error, undefined);
  assert.equal(changed.status, 101);
  assert.match(changed.stdout, /every_numeral_replays_in_both_directions \.\.\. FAILED/);
});

test("Roman fixtures exhaust the valid writer domain", () => {
  const spec = read("spec/roman.yaml");
  assert.match(spec, /1 to 3999/);
  const inputs = new Set(read("tests/fixtures/values.tsv").split("\n")
    .filter((line) => line.startsWith("roman\t"))
    .map((line) => Number(line.split("\t")[1])));
  assert.equal(inputs.size, 3999);
  for (let value = 1; value <= 3999; value += 1) {
    assert.ok(inputs.has(value), `Roman input ${value}`);
  }
  const fresh = read("tests/sverif/generated/fresh_points.tsv").split("\n");
  assert.ok(fresh.filter((line) => line.startsWith("roman_text\t")).length >= 50);
  assert.equal(fresh.filter((line) => line.startsWith("roman\t")).length, 0);
});

test("report grade equals the lowest grade of its open findings", () => {
  const report = read("docs/sverif/report.md");
  const findings = report.split("## Findings\n")[1].split("\n## ")[0];
  const grades = [...findings.matchAll(/^\| [^|]+ \| open \| ([A-F]) \|/gm)].map((match) => match[1]);
  const expected = grades.sort().at(-1) ?? "A";
  const last = report.trimEnd().split("\n").at(-1);
  assert.match(last, new RegExp(`^SVERIF: ${expected} \\d{4}-\\d{2}-\\d{2} [0-9a-f]{40}$`));
  assert.ok(last.endsWith("5838aafaedae88e388cb000982b5af3d934b8cbb"));
});
