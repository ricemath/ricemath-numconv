// Replays write_fraction and best_fraction rows of tests/sverif/generated/fresh_points.tsv
// through writeFraction and bestFractionExact, and checks the mapping of the Write error.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import * as numconv from "../index.js";

const here = new URL(".", import.meta.url);
const rows = readFileSync(
  new URL("../../../tests/sverif/generated/fresh_points.tsv", here),
  "utf8",
)
  .split("\n")
  .filter((line) => line !== "" && !line.startsWith("#"))
  .slice(1)
  .map((line) => line.split("\t"));

// Each group supplies at least 50 independent arguments. Paired readers use
// the oracle text, so a writer defect cannot hide a reader defect.
const calls = {
  roman_text: ["parseRoman", "s"],
  cardinal: ["writeCardinal", "i", "parseCardinal"],
  ordinal: ["writeOrdinal", "i"],
  ordinal_number: ["writeOrdinalNumber", "i"],
  radix: ["writeRadix", "in", "parseRadix"],
  negative_radix: ["writeNegativeRadix", "in", "parseNegativeRadix"],
  balanced_ternary: ["writeBalancedTernary", "i", "parseBalancedTernary"],
  decimal_text_to_fraction: ["decimalTextToFraction", "s"],
  float_to_fraction_exact: ["floatToFractionExact", "n"],
  best_fraction: ["bestFraction", "ni"],
  best_fraction_exact: ["bestFractionExact", "iii"],
  best_fraction_text: ["bestFractionText", "si"],
  nearest_fraction_of: ["nearestFractionOf", "ni"],
  nearest_fraction_error: ["nearestFractionError", "ni"],
  write_mixed: ["writeMixed", "ii"],
  write_fraction: ["writeFraction", "ii"],
  parse_fraction: ["parseFraction", "s"],
  is_terminating_decimal: ["isTerminatingDecimal", "i"],
  decimal_digits_needed: ["decimalDigitsNeeded", "i"],
  fraction_to_decimal_text: ["fractionToDecimalText", "iins"],
  write_feet_inches: ["writeFeetInches", "ni"],
};
const convert = { i: BigInt, n: Number, s: String };

function freshResult(name, args, want) {
  const [method, kinds, reader] = calls[name];
  const a = args.split(";");
  const values = a.map((value, index) => convert[kinds[index]](value));
  if (reader) {
    const rest = values.slice(1);
    assert.equal(
      numconv[reader](want, ...rest),
      BigInt(a[0]),
      `${reader} ${want}`,
    );
  }
  if (name === "roman_text")
    assert.equal(numconv.writeRoman(Number(want)), a[0]);
  const got = numconv[method](...values);
  if (name === "nearest_fraction_error") return got;
  if (name === "fraction_to_decimal_text")
    return `${got.text}|${got.exact ? "exact" : "inexact"}`;
  if (name === "nearest_fraction_of")
    return `${got.whole},${got.num},${got.den}`;
  if (typeof got === "object") return `${got.num}/${got.den}`;
  return String(got);
}

const counts = new Map(Object.keys(calls).map((name) => [name, 0]));
for (const [name, args, want] of rows) {
  assert.ok(Object.hasOwn(calls, name), `unknown fresh group: ${name}`);
  const got = freshResult(name, args, want);
  if (name === "nearest_fraction_error") {
    const reference = Number(want);
    const view = new DataView(new ArrayBuffer(8));
    view.setFloat64(0, reference);
    const bits = view.getBigUint64(0) & (0x7ffn << 52n);
    view.setBigUint64(0, bits);
    const ulp = Math.max(view.getFloat64(0) * Number.EPSILON, Number.MIN_VALUE);
    assert.ok(
      Number.isFinite(got) && Math.abs(got - reference) <= ulp,
      `${name} ${args}`,
    );
  } else if (name.startsWith("best_fraction")) {
    assert.ok(
      want.split("|").includes(got),
      `${name} ${args}: ${got} != ${want}`,
    );
  } else {
    assert.equal(got, want, `${name} ${args}`);
  }
  counts.set(name, counts.get(name) + 1);
}
for (const [name, size] of counts)
  assert.ok(size >= 50, `${name}: ${size} rows; need 50`);

let count = 0;
for (const [fn, argText, oracle] of rows) {
  const a = argText.split(";");
  if (fn === "write_fraction") {
    assert.equal(
      numconv.writeFraction(BigInt(a[0]), BigInt(a[1])),
      oracle,
      argText,
    );
    count += 1;
  } else if (fn === "best_fraction") {
    // best_fraction of a double is best_fraction_exact of its exact value.
    const exact = numconv.floatToFractionExact(Number(a[0]));
    const got = numconv.bestFractionExact(exact.num, exact.den, BigInt(a[1]));
    assert.equal(`${got.num}/${got.den}`, oracle, argText);
    count += 1;
  }
}
assert.ok(count >= 12);

// The Write error is code -4 from the module and maps to kind "other".
// The module cannot be made to fail so; a stand-in module returns the code of the Rust crate.
const RealModule = WebAssembly.Module;
const RealInstance = WebAssembly.Instance;
const memory = new WebAssembly.Memory({ initial: 1 });
const message = new TextEncoder().encode("internal\0the conversion failed\0");
new Uint8Array(memory.buffer).set(message, 0);
WebAssembly.Module = function Module() {};
WebAssembly.Instance = function Instance() {
  this.exports = {
    memory,
    numconv_buffer_size: () => 2048,
    numconv_output_ptr: () => 0,
    numconv_input_ptr: () => 4096,
    numconv_write_roman: () => -4,
  };
};
try {
  numconv.initSync(new Uint8Array(0));
  assert.throws(
    () => numconv.writeRoman(1),
    (e) => {
      assert.ok(e instanceof numconv.NumconvError);
      assert.equal(e.kind, "other");
      assert.equal(e.argument, "internal");
      return true;
    },
  );
} finally {
  WebAssembly.Module = RealModule;
  WebAssembly.Instance = RealInstance;
}
console.log(`replayed ${count} fresh fraction rows`);
