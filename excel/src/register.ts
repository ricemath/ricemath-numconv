import * as wrapper from "../../wasm/js/index.js";
import { setEngine, setErrorFactory } from "./engine.ts";
import type { ExcelErrorCode } from "./engine.ts";
import * as fns from "./functions.ts";

// Ambient declarations for the parts of Office.js that this page uses.
declare const Office: { onReady(callback: () => void): void };
// eslint-disable-next-line @typescript-eslint/no-namespace -- Office.js declares this global as a namespace
declare namespace CustomFunctions {
  type ErrorCode = "#NUM!" | "#N/A" | "#VALUE!";
  const ErrorCode: {
    readonly invalidNumber: "#NUM!";
    readonly notAvailable: "#N/A";
    readonly invalidValue: "#VALUE!";
  };
  class Error extends globalThis.Error {
    constructor(code: ErrorCode, message?: string);
  }
  function associate(id: string, fn: (...args: never[]) => unknown): void;
}

/** Every custom function by its id in functions.json. */
export const FUNCTION_MAP: Readonly<Record<string, (...args: never[]) => unknown>> = {
  PARSE_CARDINAL: fns.parseCardinal,
  WRITE_RADIX: fns.writeRadix,
  PARSE_RADIX: fns.parseRadix,
  WRITE_NEGATIVE_RADIX: fns.writeNegativeRadix,
  PARSE_NEGATIVE_RADIX: fns.parseNegativeRadix,
  WRITE_BALANCED_TERNARY: fns.writeBalancedTernary,
  PARSE_BALANCED_TERNARY: fns.parseBalancedTernary,
  WRITE_ROMAN: fns.writeRoman,
  PARSE_ROMAN: fns.parseRoman,
  WRITE_CARDINAL: fns.writeCardinal,
  WRITE_ORDINAL: fns.writeOrdinal,
  WRITE_ORDINAL_NUMBER: fns.writeOrdinalNumber,
  DECIMAL_TEXT_TO_FRACTION: fns.decimalTextToFraction,
  FLOAT_TO_FRACTION_EXACT: fns.floatToFractionExact,
  BEST_FRACTION: fns.bestFraction,
  BEST_FRACTION_MIXED: fns.bestFractionMixed,
  BEST_FRACTION_VALUE: fns.bestFractionValue,
  BEST_FRACTION_EXACT: fns.bestFractionExact,
  BEST_FRACTION_TEXT: fns.bestFractionText,
  NEAREST_FRACTION_OF: fns.nearestFractionOf,
  NEAREST_FRACTION_ERROR: fns.nearestFractionError,
  WRITE_MIXED: fns.writeMixed,
  WRITE_FRACTION: fns.writeFraction,
  PARSE_FRACTION: fns.parseFraction,
  PARSE_FRACTION_VALUE: fns.parseFractionValue,
  IS_TERMINATING_DECIMAL: fns.isTerminatingDecimal,
  DECIMAL_DIGITS_NEEDED: fns.decimalDigitsNeeded,
  FRACTION_TO_DECIMAL_TEXT: fns.fractionToDecimalText,
  WRITE_FEET_INCHES: fns.writeFeetInches,
};

function excelError(code: ExcelErrorCode, message: string): Error {
  const codes = CustomFunctions.ErrorCode;
  const map = {
    "#NUM!": codes.invalidNumber,
    "#N/A": codes.notAvailable,
    "#VALUE!": codes.invalidValue,
  };
  return new CustomFunctions.Error(map[code], message);
}

async function start(): Promise<void> {
  await wrapper.init(new URL("ricemath_numconv_wasm.wasm", document.baseURI));
  setEngine({ f64: wrapper });
  setErrorFactory(excelError);
  for (const [id, fn] of Object.entries(FUNCTION_MAP)) {
    CustomFunctions.associate(id, fn);
  }
}

Office.onReady((): void => {
  void start();
});
