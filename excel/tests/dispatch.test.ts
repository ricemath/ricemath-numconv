import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import * as wrapper from "../../wasm/js/index.js";
import { engine, setEngine } from "../src/engine.ts";
import * as fns from "../src/functions.ts";

await test("engine() before setEngine throws", (): void => {
  assert.throws(() => engine(), /not loaded/);
});

await test("functions equal the wrapper", (): void => {
  const path = process.env.RICEMATH_NUMCONV_WASM;
  assert.ok(path !== undefined && path !== "", "RICEMATH_NUMCONV_WASM is not set");
  wrapper.initSync(readFileSync(path));
  setEngine({ f64: wrapper });
  let rows = 0;
  for (const n of [0, 42, -7]) {
    const text = wrapper.writeCardinal(n);
    assert.equal(fns.parseCardinal(text), wrapper.parseCardinal(text).toString());
    rows++;
  }
  const cases: readonly (readonly [number, number])[] = [
    [255, 16],
    [-255, 2],
    [0, 36],
    [123456, 10],
  ];
  for (const [v, b] of cases) {
    assert.equal(fns.writeRadix(v, b), wrapper.writeRadix(v, b));
    assert.equal(fns.writeNegativeRadix(v, b), wrapper.writeNegativeRadix(v, b));
    const s = wrapper.writeRadix(v, b);
    assert.equal(fns.parseRadix(s, b), wrapper.parseRadix(s, b).toString());
    rows++;
  }
  assert.equal(rows, 7);
});

await test("invalid input throws #NUM! naming the input", (): void => {
  assert.throws(() => fns.writeRadix(1.5, 10), /#NUM!.*value/);
  assert.throws(() => fns.writeRadix(10, 99), /#NUM!.*base/);
  assert.throws(() => fns.parseCardinal("not a number"), /#NUM!/);
});
