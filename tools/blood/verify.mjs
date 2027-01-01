/** Enforce the native package boundary and inspect fresh tool output. */
import { readFileSync, readdirSync, statSync, mkdirSync, cpSync } from "node:fs";
import { resolve, relative, basename } from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

export function files(root) {
  return readdirSync(root).filter((name) => name !== ".blood").flatMap((name) => {
    const path = resolve(root, name);
    return statSync(path).isDirectory() ? files(path) : [path];
  });
}

// Blood has line comments. Keep string tokens intact, so comment-looking strings
// cannot hide code and strings that name a forbidden word are not code.
export function tokens(text) {
  return [...text.matchAll(/r(#+)"[\s\S]*?"\1|"(?:\\[\s\S]|[^"\\])*"|\/\/[^\n]*|[A-Za-z_]\w*|\d+|[^\s]/g)]
    .map((match) => match[0]).filter((token) => !token.startsWith("//"));
}

export function packageFaults(root) {
  const faults = [];
  const report = (path, reason) => faults.push(`${relative(root, path)}: ${reason}`);
  const workspace = resolve(root, "blood/workspace.blood");
  const library = resolve(root, "blood/numconv/package.blood");
  const expectedWorkspace = 'Workspace { members: ["numconv", "check", "example", "bench"], toolchain: "0.0.25" }';
  const version = readFileSync(resolve(root, "Cargo.toml"), "utf8").match(/^version\s*=\s*"([^"]+)"/m)?.[1];
  const same = (path, expected) => JSON.stringify(tokens(readFileSync(path, "utf8"))) === JSON.stringify(tokens(expected));
  if (!same(workspace, expectedWorkspace)) report(workspace, "members or compiler pin must match Blood 0.0.25");
  if (!same(library, `Package { name: "ricemath_numconv", version: "${version}", caps: [] }`)) {
    report(library, "library must match Cargo version, have caps: [], and have no dependencies or other grants");
  }
  const math = /^(exp|exp2|expm1|ln|log1p|log2|log10|pow|sin|cos|sin_cos|tan|asin|acos|atan|atan2|sinh|cosh|tanh|cbrt|hypot|erf|erfc)$/;
  for (const path of files(resolve(root, "blood"))) {
    if (!path.endsWith(".blood")) continue;
    const source = tokens(readFileSync(path, "utf8"));
    const code = source.map((token) => token.startsWith('"') || token.startsWith('r#') ? '""' : token);
    if (basename(path) === "package.blood" && code.some((token) => ["ffi", "allow_ffi", "allow_callbacks"].includes(token))) report(path, "foreign linking is forbidden");
    if (code.includes("extern") || code.includes("link")) report(path, "foreign declarations or linking are forbidden");
    if (path.startsWith(resolve(root, "blood/numconv") + "/")) {
      if (!/(?:_tests|_spec|\/tests)\.blood$/.test(path) && code.join(" ").includes("std . sys .")) report(path, "library host access is forbidden");
      if (code.some((token, index) => math.test(token) && (code[index + 1] === "(" || code[index - 1] === "."))) report(path, "standard library math calls are forbidden");
    }
  }
  const step = resolve(root, "tools/gate.d/65-blood.sh");
  const shell = readFileSync(step, "utf8").split("\n").filter((line) => !line.trimStart().startsWith("#")).join("\n");
  if (/\b(?:LD_LIBRARY_PATH|DYLD_LIBRARY_PATH|LIBRARY_PATH|RUSTFLAGS|gcc|clang|cc|rustc|ld|ar)\b|cargo\s+(?:build|rustc)\b|\s-[lL](?:\s|\w)|\.(?:a|so|dylib|lib)\b/.test(shell)) report(step, "foreign library build, linking or library path is forbidden");
  const bugs = readFileSync(resolve(root, "blood/COMPILER-BUGS.md"), "utf8");
  if (!bugs.startsWith("# Blood compiler and tool reports\n\n") || bugs.includes("<!-- user-page -->") || !bugs.includes("Each fault section must contain these parts:")) faults.push("blood/COMPILER-BUGS.md: missing report form");
  const ignored = spawnSync("git", ["check-ignore", "blood/.blood/probe", "blood/numconv/.blood/probe", "blood/check/.blood/probe"], { cwd: root, encoding: "utf8" });
  if (ignored.status !== 0 || ignored.stdout.trim().split("\n").length !== 3) faults.push(".gitignore: Blood stores must be ignored");
  return faults;
}

export function testCount(root) {
  return files(root).filter((path) => path.endsWith(".blood"))
    .reduce((count, path) => count + (readFileSync(path, "utf8").match(/^\s*test "/gm) ?? []).length, 0);
}

export function checkSummary(text, count) {
  const summaries = [...text.matchAll(/picked=(\d+) executed=(\d+) passed=(\d+) failed=(\d+) skipped=(\d+) refused=(\d+)/g)];
  if (count === 0 || summaries.length !== 1 || /cached=|\bcached\b/i.test(text)) return false;
  return summaries[0].slice(1).map(Number).every((value, index) => value === (index < 3 ? count : 0));
}

/** Every exact public function needs a native implementation and at least three rows. */
export function exactCoverageFaults(root, table) {
  const source = readFileSync(resolve(root, "src/fraction/exact.rs"), "utf8") + "\n" + readFileSync(resolve(root, "src/fraction/generated/exact.rs"), "utf8");
  const port = readFileSync(resolve(root, "blood/numconv/exact.blood"), "utf8");
  const native = files(resolve(root, "blood/numconv"))
    .filter((path) => path.endsWith(".blood"))
    .map((path) => readFileSync(path, "utf8")).join("\n");
  const names = new Set([...native.matchAll(/^pub fn (\w+)/gm)].map((match) => match[1]));
  const counts = new Map();
  const faults = [];
  for (const line of table.trimEnd().split("\n")) {
    const name = line.split("\t")[0];
    if (name.startsWith("Error.")) continue;
    if (!names.has(name)) faults.push(`${name}: table line has no native function`);
    counts.set(name, (counts.get(name) ?? 0) + 1);
  }
  for (const [, name] of source.matchAll(/^pub fn (\w+)/gm)) {
    if (name.endsWith("_ratio")) continue;
    if (port.includes(`// Not ported: ${name}:`)) {
      if (counts.has(name)) faults.push(`${name}: omitted function has replay lines`);
      continue;
    }
    if (!names.has(name)) faults.push(`${name}: native function is missing`);
    if ((counts.get(name) ?? 0) < 3) faults.push(`${name}: fewer than three replay cases`);
  }
  return faults;
}

function runReplay(root) {
  const table = readFileSync(resolve(root, "target/blood/table.tsv"), "utf8");
  const faults = exactCoverageFaults(root, table);
  if (faults.length) throw Error(faults.join("\n"));
  const lines = table.trimEnd().split("\n");
  const variants = {
    removed: lines.slice(1).join("\n") + "\n",
    duplicated: `${lines[0]}\n${table}`,
    bit: table.replace("write_roman\t1\tI", "write_roman\t0\tI"),
    unknown: table.replace("write_roman", "unknown"),
    exactCoverage: lines.filter((line) => !line.startsWith("best_fraction_exact\t")).join("\n") + "\n",
    coverage: lines.filter((line) => !line.startsWith("parse_roman\t")).join("\n") + "\n",
  };
  const run = (name) => spawnSync("bash", ["-c", 'ulimit -v 8388608 && exec nice -n 10 ../replay "$1"', "replay", `../${name}.tsv`], { cwd: resolve(root, "target/blood/work"), encoding: "utf8", timeout: 55000 });
  const good = run("table");
  if (good.status !== 0 || good.stdout.trim() !== `Blood compared ${lines.length} lines`) throw Error(`replay failed: ${good.stdout}${good.stderr}`);
  process.stdout.write(good.stdout);
  for (const [name, text] of Object.entries(variants)) {
    if (text === table) throw Error(`${name}: mutation did not change the input`);
    // Mutation artifacts stay beside the freshly built table.
    writeFileSync(resolve(root, `target/blood/${name}.tsv`), text);
    const result = run(name);
    if (result.error || result.status === 0 || !`${result.stdout}${result.stderr}`.trimEnd().split("\n").at(-1)?.startsWith("ERROR: the Blood functions and the table")) throw Error(`${name}: wrong rejection: ${result.stdout}${result.stderr}`);
    console.log(`Blood replay rejects ${name}`);
  }
}

import { writeFileSync, rmSync } from "node:fs";

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const root = resolve(".");
  switch (process.argv[2]) {
    case "version": {
      const text = readFileSync(0, "utf8");
      process.stdout.write(text);
      if (!/^blood 0\.0\.25(?: |\r?\n|$)/.test(text)) throw Error("Blood compiler must be 0.0.25");
      break;
    }
    case "package": {
      const faults = packageFaults(root);
      if (faults.length) throw Error(faults.join("\n"));
      console.log("Blood native package enforcement: ok");
      break;
    }
    case "prepare":
      rmSync(resolve(root, "target/blood"), { recursive: true, force: true });
      mkdirSync(resolve(root, "target/blood"), { recursive: true });
      cpSync(resolve(root, "blood"), resolve(root, "target/blood/work"), { recursive: true, filter: (path) => basename(path) !== ".blood" });
      break;
    case "tests": {
      const text = readFileSync(0, "utf8");
      process.stdout.write(text);
      if (!checkSummary(text, testCount(resolve(root, "target/blood/work")))) throw Error("Blood test run is cached, incomplete or unsuccessful");
      break;
    }
    case "replay": runReplay(root); break;
    default: throw Error("expected package, prepare, tests or replay");
  }
}
