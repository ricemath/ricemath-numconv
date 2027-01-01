// Calls each f32 and ratio form of docs/number-forms.tsv once with its example.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import * as numconv from "../index.js";

const here = new URL(".", import.meta.url);
numconv.initSync(readFileSync(process.argv[2] ?? new URL("../../../target/wasm32-unknown-unknown/release/ricemath_numconv_wasm.wasm", here)));

const camel = (name) => name.replace(/_(\w)/g, (_, c) => c.toUpperCase());
const list = readFileSync(new URL("../../../docs/number-forms.tsv", here), "utf8")
  .split("\n")
  .filter((line) => line !== "")
  .slice(1)
  .map((line) => line.split("\t"));

const ratioOf = (fraction) => ({ num: fraction.num, den: fraction.den });
const asRatio = (value) => {
  if (typeof value === "number") return ratioOf(numconv.floatToFractionExact(value));
  if ("whole" in value) return { num: value.whole * value.den + value.num, den: value.den };
  return ratioOf(value);
};
const toBig = (x) => {
  const [n, d = "1"] = x.split("/");
  return { num: BigInt(n), den: BigInt(d) };
};

let count = 0;
for (const [, fn, , f32, , ratio, , , example] of list) {
  const plain = numconv[camel(fn)];
  const args = example === "" ? [] : example.split(",").map((a) => a.trim());
  if (f32 !== "-") {
    const form = numconv[`${camel(fn)}F32`];
    const x = Math.fround(Number(args[0]));
    const rest = args.slice(1).map(BigInt);
    const expected = plain(x, ...rest);
    assert.deepEqual(form(Number(args[0]), ...rest), typeof expected === "number" ? Math.fround(expected) : expected, `${fn} f32`);
    count += 1;
  }
  if (ratio !== "-") {
    const form = numconv[`${camel(fn)}Ratio`];
    const rest = args.slice(1).map(BigInt);
    // 0.5, 0.375 and 2.3 as exact ratios of integers; 2.3 is 23/10 and rounds to the double 2.3.
    const exact = toBig(args[0].includes(".") ? decimal(args[0]) : args[0]);
    const expected = asRatio(plain(Number(args[0]), ...rest));
    assert.deepEqual(form(exact, ...rest), expected, `${fn} ratio`);
    count += 1;
  }
}
function decimal(text) {
  const [whole, frac] = text.split(".");
  return `${whole}${frac}/${10 ** frac.length}`;
}
assert.ok(count >= 8, `forms checked: ${count}`);

// An integer that f64 cannot hold exactly is an error; so is a zero denominator.
const big = (1n << 53n) + 1n;
for (const name of ["floatToFractionExactRatio", "bestFractionRatio", "nearestFractionOfRatio", "nearestFractionErrorRatio"]) {
  const tail = name === "floatToFractionExactRatio" ? [] : [16n];
  assert.throws(() => numconv[name](big, ...tail), numconv.NumconvError, `${name} 2^53+1`);
  assert.throws(() => numconv[name]({ num: 1n, den: 0n }, ...tail), numconv.NumconvError, `${name} den 0`);
  assert.throws(() => numconv[name](1n << 64n, ...tail), numconv.NumconvError, `${name} 2^64`);
  assert.throws(() => numconv[name]({ num: 1n, den: 1n << 63n }, ...tail), numconv.NumconvError, `${name} den 2^63`);
}
assert.deepEqual(numconv.floatToFractionExactRatio(1n << 53n), { num: 1n << 53n, den: 1n });
assert.deepEqual(numconv.floatToFractionExactRatio({ num: 1n, den: 3n }), numconv.floatToFractionExactRatio({ num: -2n, den: -6n }));
// A value above the range of f32 is an error.
assert.throws(() => numconv.floatToFractionExactF32(1e39), numconv.NumconvError);
assert.throws(() => numconv.bestFractionF32(1e39, 10n), numconv.NumconvError);
// The f32 form rounds its input to single precision.
assert.deepEqual(numconv.floatToFractionExactF32(0.1), numconv.floatToFractionExact(Math.fround(0.1)));
assert.equal(numconv.nearestFractionErrorF32(2.3, 16n), Math.fround(numconv.nearestFractionErrorF32(2.3, 16n)));
console.log(`number forms: ${count} forms checked`);
