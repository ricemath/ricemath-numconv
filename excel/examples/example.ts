import { readFileSync } from "node:fs";
import * as wrapper from "../../wasm/js/index.js";
import { setEngine } from "../src/engine.ts";
import * as fns from "../src/functions.ts";

/** Shows a cell as Excel shows it: a value, or an error code with its message. */
function cell(formula: string, run: () => string | number): string {
  try {
    const value = run();
    const shown = typeof value === "number" ? value.toPrecision(12) : value;
    return `${formula.padEnd(50)} ${shown}`;
  } catch (error: unknown) {
    const message = error instanceof Error ? error.message : String(error);
    return `${formula.padEnd(50)} ${message}`;
  }
}

const path = process.argv[2];
if (path === undefined || path === "") {
  throw new Error("usage: node --experimental-strip-types example.ts <numconv.wasm>");
}
wrapper.initSync(readFileSync(path));
setEngine({ f64: wrapper });

const rows: readonly string[] = [
  cell("=NUMCONV.WRITE_ROMAN(1994)", () => fns.writeRoman(1994)),
  cell("=NUMCONV.PARSE_ROMAN(A1)  [A1 = MCMXCIV]", () => fns.parseRoman("MCMXCIV")),
  cell("=NUMCONV.WRITE_CARDINAL(-121)", () => fns.writeCardinal(-121)),
  cell("=NUMCONV.WRITE_ORDINAL_NUMBER(21)", () => fns.writeOrdinalNumber(21)),
  cell("=NUMCONV.WRITE_RADIX(255, 16)", () => fns.writeRadix(255, 16)),
  cell("=NUMCONV.WRITE_ROMAN(4000)", () => fns.writeRoman(4000)),
  cell("=NUMCONV.PARSE_RADIX(A2, 36)  [A2 = 30 times z]", () => fns.parseRadix("z".repeat(30), 36)),
];
for (const row of rows) {
  console.log(row);
}
