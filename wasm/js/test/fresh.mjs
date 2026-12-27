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
