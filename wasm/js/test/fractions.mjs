// Replays tests/fixtures/fraction.tsv against the fraction functions of the wasm module.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
import * as numconv from "../index.js";

const here = new URL(".", import.meta.url);
const rows = readFileSync(new URL("../../../tests/fixtures/fraction.tsv", here), "utf8")
  .split("\n")
  .filter((line) => line !== "" && !line.startsWith("#"))
  .slice(1)
  .map((line) => line.split("\t"));

const show = (f) => `${f.num}/${f.den}`;
const modes = { "half-even": "half-even", "half-up": "half-up", "toward-zero": "toward-zero" };
let count = 0;
for (const [fn, argText, error, value, scale] of rows) {
  const a = argText.split(";");
  const label = `${fn} ${argText}`;
  count += 1;
  switch (fn) {
    case "decimal_text_to_fraction":
      assert.equal(show(numconv.decimalTextToFraction(a[0])), value, label);
      break;
    case "float_to_fraction_exact":
      assert.equal(show(numconv.floatToFractionExact(Number(a[0]))), value, label);
      break;
    case "best_fraction": {
      const got = show(numconv.bestFraction(Number(a[0]), BigInt(a[1])));
      assert.ok(value.split("|").includes(got), `${label}: ${got} not in ${value}`);
      break;
    }
    case "best_fraction_text":
      assert.equal(show(numconv.bestFractionText(a[0], BigInt(a[1]))), value, label);
      break;
    case "nearest_fraction_of": {
      const m = numconv.nearestFractionOf(Number(a[0]), BigInt(a[1]));
      assert.equal(`${m.whole},${m.num},${m.den}`, value, label);
      break;
    }
    case "nearest_fraction_error": {
      const x = Number(a[0]);
      const got = numconv.nearestFractionError(x, BigInt(a[1]));
      assert.ok(Math.abs(got - Number(value)) <= 1e-15 * Math.abs(x) + 1e-300, label);
      break;
    }
    case "write_feet_inches":
      assert.equal(numconv.writeFeetInches(Number(a[0]), BigInt(a[1])), value, label);
      break;
    case "fraction_to_decimal_text": {
      const got = numconv.fractionToDecimalText(BigInt(a[0]), BigInt(a[1]), Number(a[2]), modes[a[3]]);
      assert.deepEqual(got, { text: value, exact: scale === "exact" }, label);
      break;
    }
    case "write_mixed":
      assert.equal(numconv.writeMixed(BigInt(a[0]), BigInt(a[1])), value, label);
      break;
    case "parse_fraction":
      if (error === "") {
        assert.equal(show(numconv.parseFraction(a[0])), value, label);
      } else {
        assert.throws(() => numconv.parseFraction(a[0]), numconv.NumconvError, label);
      }
      break;
    case "is_terminating_decimal":
      assert.equal(numconv.isTerminatingDecimal(BigInt(a[0])), value === "true", label);
      break;
    case "decimal_digits_needed":
      assert.equal(numconv.decimalDigitsNeeded(BigInt(a[0])), Number(value), label);
      break;
    default:
      assert.fail(`unknown function ${fn}`);
  }
}
assert.ok(count > 1000);

// Invalid input gives a NumconvError with the kind, the argument and the reason.
function fails(call, kind, argument) {
  assert.throws(call, (e) => {
    assert.ok(e instanceof numconv.NumconvError);
    assert.equal(e.kind, kind);
    assert.equal(e.argument, argument);
    return true;
  });
}
fails(() => numconv.bestFraction(0.5, 0n), "invalid", "max_denominator");
fails(() => numconv.bestFraction(Number.NaN, 5n), "invalid", "x");
fails(() => numconv.floatToFractionExact(1e300), "overflow", "float_to_fraction_exact");
fails(() => numconv.writeMixed(1n, 0n), "invalid", "den");
fails(() => numconv.decimalDigitsNeeded(3n), "invalid", "den");
fails(() => numconv.fractionToDecimalText(1n, 3n, 101), "invalid", "digits");
assert.equal(show(numconv.bestFraction(Math.PI, 10n)), "22/7");
assert.equal(numconv.writeFeetInches(23.99, 16n), "2' 0\"");
console.log(`replayed ${count} fraction rows`);
