/** User-page example and public-name rejection tests. */
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { pageFaults, coverageFaults } from "./page.mjs";

const root = resolve(".");
const page = () => readFileSync("blood/README.md", "utf8");
const source = () => readFileSync("blood/example/main.blood", "utf8");

test("page matches the complete example and its fresh output", () => {
  const text = page();
  const output = text.match(/<!-- example-output -->\n```text\n([\s\S]*?)```/)[1];
  assert.deepEqual(pageFaults(text, source(), output), []);
  assert.ok(pageFaults(text, `${source()}\n// changed\n`, output).some((fault) => fault.includes("code")));
  assert.ok(pageFaults(text, source(), `${output}extra\n`).some((fault) => fault.includes("output")));
  assert.ok(pageFaults(text.replace("pre-alpha", "stable"), source(), output).length > 0);
});

test("every Rust name is native or explicitly omitted with a reason", () => {
  assert.deepEqual(coverageFaults(root, page()), []);
  assert.ok(coverageFaults(root, page(), ["new_public_function"]).some((fault) => fault.includes("new_public_function")));
  assert.ok(coverageFaults(root, page().replaceAll("nearest_fraction_error_u", "missing_name")).some((fault) => fault.includes("nearest_fraction_error_u")));
  assert.ok(coverageFaults(root, page().replaceAll("float_to_fraction_exact_ratio", "missing_ratio")).some((fault) => fault.includes("float_to_fraction_exact_ratio")));
});
