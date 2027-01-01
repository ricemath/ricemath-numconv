import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";
import * as wrapper from "../../wasm/js/index.js";
import { setEngine } from "../src/engine.ts";
import * as fns from "../src/functions.ts";
import { doubleBits, parseFixtureText, readValues } from "./lib/fixtures.ts";

const MAX_SAFE = BigInt(Number.MAX_SAFE_INTEGER);

/** Wrapper functions with no custom function. Each entry has a technical reason. */
const UNBOUND: Readonly<Record<string, string>> = {
  bestFractionF32: "Excel cells use double precision and have no single precision type.",
  bestFractionRatio: "Excel cells cannot carry bigint ratio fields.",
  floatToFractionExactF32: "Excel cells use double precision and have no single precision type.",
  floatToFractionExactRatio: "Excel cells cannot carry bigint ratio fields.",
  nearestFractionErrorF32: "Excel cells use double precision and have no single precision type.",
  nearestFractionErrorRatio: "Excel cells cannot carry bigint ratio fields.",
  nearestFractionOfF32: "Excel cells use double precision and have no single precision type.",
  nearestFractionOfRatio: "Excel cells cannot carry bigint ratio fields.",
};

const NOT_MEMBERS = new Set(["init", "initSync", "NumconvError"]);

function loadEngine(): void {
  const path = process.env.RICEMATH_NUMCONV_WASM;
  assert.ok(path !== undefined && path !== "", "RICEMATH_NUMCONV_WASM is not set");
  wrapper.initSync(readFileSync(path));
  setEngine({ f64: wrapper });
}

/** Exact skip rule: an integer argument whose absolute value is above 2^53. */
function tooBig(args: readonly string[]): boolean {
  return args.some((a) => {
    if (!/^-?\d+$/.test(a)) {
      return false;
    }
    const n = BigInt(a);
    return n > MAX_SAFE || n < -MAX_SAFE;
  });
}

function mappedError(error: string): RegExp {
  return error === "invalid" ? /#NUM!/ : /#VALUE!/;
}

interface Counts {
  replayed: number;
  skipped: number;
}

/** Replays one row through the custom function and the wrapper. */
function replayRow(
  fn: string,
  args: readonly string[],
  error: string,
  value: string,
  counts: Counts,
): void {
  const a0 = args[0] ?? "";
  const base = Number(args[1]);
  if (tooBig(args)) {
    counts.skipped++;
    return;
  }
  const num = Number(a0);
  counts.replayed++;
  switch (fn) {
    case "roman":
      assert.equal(fns.writeRoman(num), value);
      assert.equal(fns.writeRoman(num), wrapper.writeRoman(num));
      assert.equal(doubleBits(fns.parseRoman(value)), doubleBits(num));
      assert.equal(doubleBits(fns.parseRoman(value)), doubleBits(wrapper.parseRoman(value)));
      break;
    case "parse_roman":
      assert.throws(() => fns.parseRoman(a0), mappedError(error));
      break;
    case "cardinal":
      assert.equal(fns.writeCardinal(num), value);
      assert.equal(fns.writeCardinal(num), wrapper.writeCardinal(num));
      assert.equal(fns.parseCardinal(value), wrapper.parseCardinal(value).toString());
      assert.equal(fns.parseCardinal(value), a0);
      break;
    case "ordinal":
      assert.equal(fns.writeOrdinal(num), value);
      assert.equal(fns.writeOrdinal(num), wrapper.writeOrdinal(num));
      break;
    case "ordinal_number":
      assert.equal(fns.writeOrdinalNumber(num), value);
      assert.equal(fns.writeOrdinalNumber(num), wrapper.writeOrdinalNumber(num));
      break;
    case "parse_cardinal":
      assert.throws(() => fns.parseCardinal(a0), mappedError(error));
      break;
    case "radix":
      assert.equal(fns.writeRadix(num, base), value);
      assert.equal(fns.parseRadix(value, base), a0);
      assert.equal(fns.parseRadix(value, base), wrapper.parseRadix(value, base).toString());
      break;
    case "negative_radix":
      assert.equal(fns.writeNegativeRadix(num, base), value);
      assert.equal(fns.parseNegativeRadix(value, base), a0);
      assert.equal(
        fns.parseNegativeRadix(value, base),
        wrapper.parseNegativeRadix(value, base).toString(),
      );
      break;
    case "balanced_ternary":
      assert.equal(fns.writeBalancedTernary(num), value);
      assert.equal(fns.parseBalancedTernary(value), a0);
      assert.equal(fns.parseBalancedTernary(value), wrapper.parseBalancedTernary(value).toString());
      break;
    default:
      counts.replayed--;
      throw new Error(`fixture function without a custom function: ${fn}`);
  }
}

await test("fixture reader skips # lines and the header", (): void => {
  const rows = parseFixtureText("# c\nfunction\targs\terror\tvalue\nroman\t4\t\tIV\n");
  assert.equal(rows.length, 1);
  assert.deepEqual(rows[0], { fn: "roman", args: ["4"], error: "", value: "IV" });
});

await test("doubleBits reads the bits of a double", (): void => {
  assert.equal(doubleBits(1), 0x3ff0000000000000n);
  assert.equal(doubleBits(-0), 0x8000000000000000n);
});

await test("every wrapper function has one custom function", (): void => {
  loadEngine();
  const members = Object.keys(wrapper).filter(
    (k) => !NOT_MEMBERS.has(k) && typeof (wrapper as Record<string, unknown>)[k] === "function",
  );
  const missing = members.filter((k) => typeof (fns as Record<string, unknown>)[k] !== "function");
  assert.deepEqual(
    missing,
    Object.keys(UNBOUND),
    `wrapper members without a custom function: ${missing.join(", ")}`,
  );
  assert.equal(members.length - Object.keys(UNBOUND).length, 26);
});

await test("every fixture row of a bound function replays", (): void => {
  loadEngine();
  const counts: Counts = { replayed: 0, skipped: 0 };
  const rows = readValues();
  assert.equal(rows.length, 4641);
  for (const r of rows) {
    replayRow(r.fn, r.args, r.error, r.value, counts);
  }
  console.log(
    `replayed ${String(counts.replayed)} rows, skipped ${String(counts.skipped)} above 2^53`,
  );
  assert.equal(counts.replayed + counts.skipped, 4641);
  assert.ok(counts.replayed > 4000, "replay count is too small");
});
