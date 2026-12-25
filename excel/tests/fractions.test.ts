import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import * as wrapper from "../../wasm/js/index.js";
import { setEngine } from "../src/engine.ts";
import * as fns from "../src/functions.ts";

const path = process.env.RICEMATH_NUMCONV_WASM;
assert.ok(path !== undefined && path !== "", "RICEMATH_NUMCONV_WASM is not set");
wrapper.initSync(readFileSync(path));
setEngine({ f64: wrapper });

const rows = readFileSync(new URL("../../tests/fixtures/fraction.tsv", import.meta.url), "utf8")
  .split("\n")
  .filter((line) => line !== "" && !line.startsWith("#"))
  .slice(1)
  .map((line) => line.split("\t"));

await test("fraction functions replay the reference rows", (): void => {
  let count = 0;
  for (const [fn, argText, error, value] of rows) {
    const a = (argText ?? "").split(";");
    count++;
    if (fn === "decimal_text_to_fraction") {
      assert.equal(fns.decimalTextToFraction(a[0] ?? ""), value);
    } else if (fn === "best_fraction") {
      const got = fns.bestFraction(Number(a[0]), Number(a[1]));
      assert.ok(value?.split("|").includes(got), `${argText ?? ""}: ${got}`);
    } else if (fn === "write_mixed" && Math.abs(Number(a[0])) <= Number.MAX_SAFE_INTEGER) {
      if (Number(a[1]) <= Number.MAX_SAFE_INTEGER) {
        assert.equal(fns.writeMixed(Number(a[0]), Number(a[1])), value);
      }
    } else if (fn === "parse_fraction" && error === "") {
      assert.equal(fns.parseFraction(a[0] ?? ""), value);
      const [n, d] = (value ?? "").split("/").map(Number);
      assert.equal(fns.parseFractionValue(a[0] ?? ""), (n ?? 0) / (d ?? 1));
    } else if (fn === "write_feet_inches") {
      assert.equal(fns.writeFeetInches(Number(a[0]), Number(a[1])), value);
    }
  }
  assert.ok(count > 1000);
});

await test("examples of the task", (): void => {
  assert.equal(fns.bestFraction(Math.PI, 10), "22/7");
  assert.equal(fns.bestFractionMixed(Math.PI, 10), "3 1/7");
  assert.equal(fns.nearestFractionOf(2.3125, 16), "2 5/16");
  assert.equal(fns.fractionToDecimalText(1, 8, 3, "half-even"), "0.125");
  assert.equal(fns.fractionToDecimalText(1, 8, 3, ""), "0.125");
  assert.equal(fns.isTerminatingDecimal(8), true);
  assert.equal(fns.decimalDigitsNeeded(8), 3);
});

await test("invalid input throws #NUM! naming the input", (): void => {
  assert.throws(() => fns.bestFraction(0.5, 0), /#NUM!.*max_denominator/);
  assert.throws(() => fns.writeMixed(1, 0), /#NUM!.*den/);
  assert.throws(() => fns.fractionToDecimalText(1, 3, 2, "up"), /#NUM!.*rounding/);
  assert.throws(() => fns.decimalDigitsNeeded(3), /#NUM!.*den/);
});
