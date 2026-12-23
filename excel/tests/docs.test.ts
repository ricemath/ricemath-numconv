import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const DOC = fileURLToPath(new URL("../../docs/excel.md", import.meta.url));
const EXAMPLE = fileURLToPath(new URL("../examples/example.ts", import.meta.url));
const FUNCTIONS = fileURLToPath(new URL("../generated/functions.json", import.meta.url));
const MARKER = "<!-- expected output of excel/examples/example.ts -->";

interface FunctionsFile {
  readonly functions: readonly { readonly id: string }[];
}

function wasmPath(): string {
  const path = process.env.RICEMATH_NUMCONV_WASM;
  assert.ok(path !== undefined && path !== "", "RICEMATH_NUMCONV_WASM is not set");
  return path;
}

/** The text of the fenced block of a given kind that follows a start position. */
function block(doc: string, kind: string, from: number): string {
  const open = "```" + kind + "\n";
  const start = doc.indexOf(open, from);
  assert.ok(start >= 0, `no ${kind} block after position ${String(from)}`);
  const end = doc.indexOf("\n```", start + open.length);
  assert.ok(end >= 0, `the ${kind} block is not closed`);
  return doc.slice(start + open.length, end + 1);
}

await test("the example output equals the block after the marker", (): void => {
  const doc = readFileSync(DOC, "utf8");
  const marker = doc.indexOf(MARKER);
  assert.ok(marker >= 0, "the marker line is missing");
  const expected = block(doc, "text", marker).split("\n");
  const actual = execFileSync(
    process.execPath,
    ["--experimental-strip-types", "--no-warnings", EXAMPLE, wasmPath()],
    { encoding: "utf8" },
  ).split("\n");
  assert.ok(actual.length > 5, "the example printed too few lines");
  for (const [index, line] of actual.entries()) {
    assert.equal(expected[index], line, `docs/excel.md output line ${String(index + 1)} differs`);
  }
  assert.equal(expected.length, actual.length);
});

await test("the ts block equals the example source", (): void => {
  const doc = readFileSync(DOC, "utf8");
  assert.equal(block(doc, "ts", doc.indexOf(MARKER)), readFileSync(EXAMPLE, "utf8"));
});

await test("the document names every function id", (): void => {
  const doc = readFileSync(DOC, "utf8");
  const file = JSON.parse(readFileSync(FUNCTIONS, "utf8")) as FunctionsFile;
  assert.ok(file.functions.length > 0, "functions.json has no function");
  for (const fn of file.functions) {
    assert.ok(doc.includes(`NUMCONV.${fn.id}`), `${fn.id} is not in the table`);
    assert.ok(doc.includes(`### \`${fn.id}\``), `${fn.id} has no section`);
  }
});

await test("the document has its sections and no TODO", (): void => {
  const doc = readFileSync(DOC, "utf8");
  const headings = [
    "## Functions",
    "## Errors",
    "### How it works",
    "### Build and sideload",
    "### Lint and tests",
    "## Example",
  ];
  for (const heading of headings) {
    assert.ok(doc.includes(`\n${heading}\n`), `heading ${heading} is missing`);
  }
  assert.ok(doc.includes("owner steps"), "sideload steps are not marked as owner steps");
  assert.ok(!doc.includes("TODO"), "the document has a TODO");
});
