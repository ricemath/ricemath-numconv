import type * as Wrapper from "../../wasm/js/index.d.ts";

/** The loaded wrapper: its double-precision functions. */
export interface Engine {
  readonly f64: typeof Wrapper;
}

/** Excel error codes that a custom function can give. */
export type ExcelErrorCode = "#NUM!" | "#N/A" | "#VALUE!";

type ErrorFactory = (code: ExcelErrorCode, message: string) => Error;

let current: Engine | undefined;

let factory: ErrorFactory = (code, message) => new Error(`${code} ${message}`);

/** Sets the loaded engine. */
export function setEngine(value: Engine): void {
  current = value;
}

/** Gives the loaded engine; throws before setEngine. */
export function engine(): Engine {
  if (current === undefined) {
    throw new Error("numconv engine is not loaded");
  }
  return current;
}

/** Sets the function that makes Excel errors (CustomFunctions.Error in the add-in). */
export function setErrorFactory(value: ErrorFactory): void {
  factory = value;
}

function isNumconvError(error: unknown): error is Wrapper.NumconvError {
  return (
    error instanceof Error &&
    "kind" in error &&
    "argument" in error &&
    typeof error.kind === "string" &&
    typeof error.argument === "string"
  );
}

/** Runs a wrapper call and maps a NumconvError to an Excel error. */
export function call<T>(fn: () => T): T {
  try {
    return fn();
  } catch (error: unknown) {
    if (isNumconvError(error)) {
      if (error.kind === "invalid") {
        throw factory("#NUM!", `invalid input: ${error.argument}`);
      }
      throw factory("#VALUE!", `${error.kind}: ${error.argument}`);
    }
    throw error;
  }
}
