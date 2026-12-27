// Replays tests/fixtures/values.tsv against the wasm module and checks the error contract.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import * as numconv from "../index.js";

const here = new URL(".", import.meta.url);
const wasmPath = process.argv[2] ?? new URL("../numconv.wasm", here);
numconv.initSync(readFileSync(wasmPath));

const rows = readFileSync(new URL("../../../tests/fixtures/values.tsv", here), "utf8")
  .split("\n")
  .slice(2)
  .filter((line) => line !== "")
  .map((line) => line.split("\t"));

const writers = {
  roman: (a) => numconv.writeRoman(Number(a[0])),
  cardinal: (a) => numconv.writeCardinal(BigInt(a[0])),
  ordinal: (a) => numconv.writeOrdinal(BigInt(a[0])),
  ordinal_number: (a) => numconv.writeOrdinalNumber(BigInt(a[0])),
  radix: (a) => numconv.writeRadix(BigInt(a[0]), Number(a[1])),
  negative_radix: (a) => numconv.writeNegativeRadix(BigInt(a[0]), Number(a[1])),
  balanced_ternary: (a) => numconv.writeBalancedTernary(BigInt(a[0])),
};
const readers = {
  cardinal: (v) => numconv.parseCardinal(v),
  radix: (v, a) => numconv.parseRadix(v, Number(a[1])),
  negative_radix: (v, a) => numconv.parseNegativeRadix(v, Number(a[1])),
  balanced_ternary: (v) => numconv.parseBalancedTernary(v),
};
const rejects = {
  parse_roman: (a) => numconv.parseRoman(a[0]),
  parse_cardinal: (a) => numconv.parseCardinal(a[0]),
};

let count = 0;
for (const [fn, argText, error, value] of rows) {
  const args = argText.split(";");
  count += 1;
  if (fn in rejects) {
    assert.throws(
      () => rejects[fn](args),
      (e) => {
        assert.ok(e instanceof numconv.NumconvError);
        assert.equal(e.kind, error);
        assert.ok(e.argument.length > 0 && e.reason.length > 0, JSON.stringify(e));
        return true;
      },
      `${fn} ${argText}`,
    );
    continue;
  }
  assert.equal(error, "", `${fn} ${argText}`);
  assert.equal(writers[fn](args), value, `${fn} ${argText}`);
  if (fn === "roman") {
    assert.equal(numconv.parseRoman(value), Number(args[0]));
  } else if (fn in readers) {
    assert.equal(readers[fn](value, args), BigInt(args[0]), `${fn} parse ${value}`);
  }
}
assert.ok(count > 4000);

// Extreme values.
const MAX = (1n << 127n) - 1n;
assert.equal(numconv.parseRadix(numconv.writeRadix(-MAX - 1n, 36), 36), -MAX - 1n);
assert.equal(numconv.parseRadix(numconv.writeRadix(MAX, 2), 2), MAX);
assert.equal(numconv.parseCardinal(numconv.writeCardinal(MAX)), MAX);
assert.ok(numconv.writeOrdinalNumber((1n << 128n) - 1n).endsWith("th"));
assert.equal(numconv.writeRoman(1994), "MCMXCIV");

function fails(call, kind, argument) {
  assert.throws(call, (e) => {
    assert.ok(e instanceof numconv.NumconvError && e instanceof Error);
    assert.equal(e.kind, kind);
    assert.equal(e.argument, argument);
    assert.ok(e.reason.length > 0);
    assert.equal(e.message, `${e.argument}: ${e.reason}`);
    return true;
  });
}
fails(() => numconv.writeRoman(0), "invalid", "value");
fails(() => numconv.writeRoman(4000), "invalid", "value");
fails(() => numconv.writeRoman(1e12), "invalid", "value");
fails(() => numconv.parseRoman("IIII"), "invalid", "text");
fails(() => numconv.parseRadix("12", 2), "invalid", "text");
fails(() => numconv.writeRadix(5n, 1), "invalid", "base");
fails(() => numconv.writeRadix(5n, 37), "invalid", "base");
fails(() => numconv.writeRadix(1.5, 10), "invalid", "value");
fails(() => numconv.writeCardinal(1n << 127n), "overflow", "value");
fails(() => numconv.writeOrdinal(-1n), "overflow", "value");
fails(() => numconv.parseRadix("1".repeat(5000), 2), "length", "text");

// After errors the module still works, and its memory does not grow.
const pages = (() => {
  numconv.writeRoman(1);
  return process.memoryUsage().arrayBuffers;
})();
for (let i = 0; i < 20000; i += 1) {
  assert.ok(numconv.writeRoman(1 + (i % 3999)).length > 0);
  assert.throws(() => numconv.parseRoman("IIII"));
}
assert.equal(numconv.writeRoman(4), "IV");
assert.ok(process.memoryUsage().arrayBuffers - pages < 1 << 20);
await import("./fractions.mjs");
// Last: it replaces the module with a stand-in to test the Write error.
await import("./fresh.mjs");
console.log(`replayed ${count} fixture rows`);
