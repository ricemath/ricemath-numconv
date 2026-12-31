// Replays write_fraction and best_fraction rows of tests/sverif/generated/fresh_points.tsv
// through writeFraction and bestFractionExact, and checks the mapping of the Write error.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import * as numconv from "../index.js";

const here = new URL(".", import.meta.url);
const rows = readFileSync(new URL("../../../tests/sverif/generated/fresh_points.tsv", here), "utf8")
  .split("\n")
  .filter((line) => line !== "" && !line.startsWith("#"))
  .slice(1)
  .map((line) => line.split("\t"));

// Each group supplies at least 50 independent arguments. Paired readers use
// the oracle text, so a writer defect cannot hide a reader defect.
const fraction = (f) => `${f.num}/${f.den}`;
const calls = {
  roman_text: (a, want) => {
    assert.equal(numconv.writeRoman(Number(want)), a[0]);
    return String(numconv.parseRoman(a[0]));
  },
  cardinal: (a, want) => {
    assert.equal(numconv.parseCardinal(want), BigInt(a[0]));
    return numconv.writeCardinal(BigInt(a[0]));
  },
  ordinal: (a) => numconv.writeOrdinal(BigInt(a[0])),
  ordinal_number: (a) => numconv.writeOrdinalNumber(BigInt(a[0])),
  radix: (a, want) => {
    assert.equal(numconv.parseRadix(want, Number(a[1])), BigInt(a[0]));
    return numconv.writeRadix(BigInt(a[0]), Number(a[1]));
  },
  negative_radix: (a, want) => {
    assert.equal(numconv.parseNegativeRadix(want, Number(a[1])), BigInt(a[0]));
    return numconv.writeNegativeRadix(BigInt(a[0]), Number(a[1]));
  },
  balanced_ternary: (a, want) => {
    assert.equal(numconv.parseBalancedTernary(want), BigInt(a[0]));
    return numconv.writeBalancedTernary(BigInt(a[0]));
  },
  decimal_text_to_fraction: (a) => fraction(numconv.decimalTextToFraction(a[0])),
  float_to_fraction_exact: (a) => fraction(numconv.floatToFractionExact(Number(a[0]))),
  best_fraction: (a) => fraction(numconv.bestFraction(Number(a[0]), BigInt(a[1]))),
  best_fraction_exact: (a) =>
    fraction(numconv.bestFractionExact(BigInt(a[0]), BigInt(a[1]), BigInt(a[2]))),
  best_fraction_text: (a) => fraction(numconv.bestFractionText(a[0], BigInt(a[1]))),
  nearest_fraction_of: (a) => {
    const f = numconv.nearestFractionOf(Number(a[0]), BigInt(a[1]));
    return `${f.whole},${f.num},${f.den}`;
  },
  nearest_fraction_error: (a) => numconv.nearestFractionError(Number(a[0]), BigInt(a[1])),
  write_mixed: (a) => numconv.writeMixed(BigInt(a[0]), BigInt(a[1])),
  write_fraction: (a) => numconv.writeFraction(BigInt(a[0]), BigInt(a[1])),
  parse_fraction: (a) => fraction(numconv.parseFraction(a[0])),
  is_terminating_decimal: (a) => String(numconv.isTerminatingDecimal(BigInt(a[0]))),
  decimal_digits_needed: (a) => String(numconv.decimalDigitsNeeded(BigInt(a[0]))),
  fraction_to_decimal_text: (a) => {
    const f = numconv.fractionToDecimalText(BigInt(a[0]), BigInt(a[1]), Number(a[2]), a[3]);
    return `${f.text}|${f.exact ? "exact" : "inexact"}`;
  },
  write_feet_inches: (a) => numconv.writeFeetInches(Number(a[0]), BigInt(a[1])),
};

const counts = new Map(Object.keys(calls).map((name) => [name, 0]));
for (const [name, args, want] of rows) {
  assert.ok(Object.hasOwn(calls, name), `unknown fresh group: ${name}`);
  const got = calls[name](args.split(";"), want);
  if (name === "nearest_fraction_error") {
    const reference = Number(want);
    const view = new DataView(new ArrayBuffer(8));
    view.setFloat64(0, reference);
    const bits = view.getBigUint64(0) & (0x7ffn << 52n);
    view.setBigUint64(0, bits);
    const ulp = Math.max(view.getFloat64(0) * Number.EPSILON, Number.MIN_VALUE);
    assert.ok(Number.isFinite(got) && Math.abs(got - reference) <= ulp, `${name} ${args}`);
  } else if (name.startsWith("best_fraction")) {
    assert.ok(want.split("|").includes(got), `${name} ${args}: ${got} != ${want}`);
  } else {
    assert.equal(got, want, `${name} ${args}`);
  }
  counts.set(name, counts.get(name) + 1);
}
for (const [name, size] of counts) assert.ok(size >= 50, `${name}: ${size} rows; need 50`);

let count = 0;
for (const [fn, argText, oracle] of rows) {
  const a = argText.split(";");
  if (fn === "write_fraction") {
    assert.equal(numconv.writeFraction(BigInt(a[0]), BigInt(a[1])), oracle, argText);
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
