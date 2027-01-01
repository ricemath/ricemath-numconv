/** Compare the user example and account for all public Rust function names. */
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { files } from "./verify.mjs";

export function pageFaults(page, source, output) {
  const faults = [];
  const code = page.match(/<!-- example-code -->\n```blood\n([\s\S]*?)```/);
  const expected = page.match(/<!-- example-output -->\n```text\n([\s\S]*?)```/);
  if (!code || code[1] !== source) faults.push("blood/README.md: example code differs from blood/example/main.blood");
  if (!expected || expected[1] !== output) faults.push("blood/README.md: example output differs from fresh program output");
  for (const required of ["pre-alpha", "not for production use", "tested with Blood 0.0.25 only", "COMPILER-BUGS.md"]) {
    if (!page.includes(required)) faults.push(`blood/README.md: missing ${required}`);
  }
  return faults;
}

export function coverageFaults(root, page, additional = []) {
  const rust = files(resolve(root, "src")).filter((path) => path.endsWith(".rs"))
    .map((path) => readFileSync(path, "utf8")).join("\n");
  const native = files(resolve(root, "blood/numconv")).filter((path) => path.endsWith(".blood"))
    .map((path) => readFileSync(path, "utf8")).join("\n");
  const names = new Set([...native.matchAll(/^pub fn (\w+)/gm)].map((match) => match[1]));
  const omittedLine = page.match(/^Not in this language: (.+)$/m)?.[1] ?? "";
  const omitted = new Set([...omittedLine.matchAll(/`(\w+)`/g)].map((match) => match[1]));
  const faults = [];
  for (const name of [...rust.matchAll(/^pub (?:const )?fn (\w+)/gm)].map((match) => match[1]).concat(additional)) {
    if (!names.has(name) && !omitted.has(name)) faults.push(`${name}: neither a native function nor on Not in this language`);
    if (/_(ratio|i64|u|propagate)$/.test(name) && !omitted.has(name)) faults.push(`${name}: shared number form must be listed as unavailable`);
  }
  for (const [, name, reason] of native.matchAll(/^\/\/ Not ported: (\w+): (.+)$/gm)) {
    if (!omitted.has(name) || !omittedLine.includes(reason)) faults.push(`${name}: missing Not ported name or reason on user page`);
  }
  return faults;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const page = readFileSync("blood/README.md", "utf8");
  const faults = coverageFaults(resolve("."), page);
  faults.push(...pageFaults(page, readFileSync("blood/example/main.blood", "utf8"), readFileSync(0, "utf8")));
  if (faults.length) throw Error(faults.join("\n"));
  console.log("Blood user page, example and public function coverage: ok");
}
