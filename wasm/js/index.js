// @ricemath/numconv: numbers as text and back. Plain JavaScript values, no wasm-bindgen.

/** @typedef {"invalid" | "length" | "overflow" | "other"} ErrorKind */

/** @type {readonly ErrorKind[]} */
const KINDS = ["invalid", "length", "overflow", "other"];
const I128_MIN = -(1n << 127n);
const I128_MAX = (1n << 127n) - 1n;
const U128_MAX = (1n << 128n) - 1n;
const MASK64 = (1n << 64n) - 1n;

/** The error of every function: the kind, the argument name and the reason. */
export class NumconvError extends Error {
  /**
   * @param {ErrorKind} kind
   * @param {string} argument
   * @param {string} reason
   */
  constructor(kind, argument, reason) {
    super(`${argument}: ${reason}`);
    this.name = "NumconvError";
    this.kind = kind;
    this.argument = argument;
    this.reason = reason;
  }
}

/**
 * @typedef {object} Exports
 * @property {WebAssembly.Memory} memory
 * @property {() => number} numconv_input_ptr
 * @property {() => number} numconv_output_ptr
 * @property {() => number} numconv_buffer_size
 * @property {(...args: (number | bigint)[]) => number} numconv_write_roman
 * @property {(...args: (number | bigint)[]) => number} numconv_write_cardinal
 * @property {(...args: (number | bigint)[]) => number} numconv_write_ordinal
 * @property {(...args: (number | bigint)[]) => number} numconv_write_ordinal_number
 * @property {(...args: (number | bigint)[]) => number} numconv_write_radix
 * @property {(...args: (number | bigint)[]) => number} numconv_write_negative_radix
 * @property {(...args: (number | bigint)[]) => number} numconv_write_balanced_ternary
 * @property {(...args: (number | bigint)[]) => number} numconv_parse_roman
 * @property {(...args: (number | bigint)[]) => number} numconv_parse_cardinal
 * @property {(...args: (number | bigint)[]) => number} numconv_parse_radix
 * @property {(...args: (number | bigint)[]) => number} numconv_parse_negative_radix
 * @property {(...args: (number | bigint)[]) => number} numconv_parse_balanced_ternary
 * @property {(...args: (number | bigint)[]) => number} numconv_decimal_text_to_fraction
* @property {(...args: (number | bigint)[]) => number} numconv_float_to_fraction_exact
* @property {(...args: (number | bigint)[]) => number} numconv_best_fraction
* @property {(...args: (number | bigint)[]) => number} numconv_best_fraction_exact
* @property {(...args: (number | bigint)[]) => number} numconv_best_fraction_text
* @property {(...args: (number | bigint)[]) => number} numconv_nearest_fraction_of
* @property {(...args: (number | bigint)[]) => number} numconv_nearest_fraction_error
* @property {(...args: (number | bigint)[]) => number} numconv_write_mixed
* @property {(...args: (number | bigint)[]) => number} numconv_write_fraction
* @property {(...args: (number | bigint)[]) => number} numconv_parse_fraction
* @property {(...args: (number | bigint)[]) => number} numconv_is_terminating_decimal
* @property {(...args: (number | bigint)[]) => number} numconv_decimal_digits_needed
* @property {(...args: (number | bigint)[]) => number} numconv_fraction_to_decimal_text
* @property {(...args: (number | bigint)[]) => number} numconv_write_feet_inches
 */

/** @type {Exports | null} */
let wasm = null;
const encoder = new TextEncoder();
const decoder = new TextDecoder("utf-8", { fatal: true });

/**
 * Starts the module from the bytes of numconv.wasm.
 * @param {BufferSource} bytes
 * @returns {void}
 */
export function initSync(bytes) {
  const module = new WebAssembly.Module(bytes);
  const instance = new WebAssembly.Instance(module, {});
  wasm = /** @type {Exports} */ (/** @type {unknown} */ (instance.exports));
}

/**
 * Starts the module. Without a source it fetches numconv.wasm next to this file.
 * @param {BufferSource | Response | Promise<Response> | URL | string} [source]
 * @returns {Promise<void>}
 */
export async function init(source) {
  const given = source ?? new URL("numconv.wasm", import.meta.url);
  const value = await (typeof given === "string" || given instanceof URL
    ? fetch(given)
    : given);
  if (value instanceof Response) {
    initSync(await value.arrayBuffer());
  } else {
    initSync(value);
  }
}

/** @returns {Exports} */
function ready() {
  if (wasm === null) {
    throw new NumconvError("other", "module", "call init or initSync first");
  }
  return wasm;
}

/**
 * @param {Exports} w
 * @param {number} code
 * @returns {Uint8Array}
 */
function output(w, code) {
  const bytes = new Uint8Array(w.memory.buffer, w.numconv_output_ptr(), Math.abs(code));
  return bytes;
}

/**
 * @param {Exports} w
 * @param {number} code
 * @returns {Uint8Array}
 */
function check(w, code) {
  if (code >= 0) {
    return output(w, code);
  }
  const size = w.numconv_buffer_size();
  const raw = new Uint8Array(w.memory.buffer, w.numconv_output_ptr(), size);
  let end = raw.indexOf(0);
  if (end < 0) end = 0;
  const rest = raw.subarray(end + 1);
  let stop = rest.indexOf(0);
  if (stop < 0) stop = rest.length;
  const text = new TextDecoder();
  throw new NumconvError(
    KINDS[-code - 1] ?? "other",
    text.decode(raw.subarray(0, end)),
    text.decode(rest.subarray(0, stop)),
  );
}

/**
 * @param {Exports} w
 * @param {string} text
 * @returns {number}
 */
function putText(w, text) {
  if (typeof text !== "string") {
    throw new NumconvError("invalid", "text", "must be a string");
  }
  const bytes = encoder.encode(text);
  const size = w.numconv_buffer_size();
  if (bytes.length > size) {
    throw new NumconvError("length", "text", `length ${bytes.length}, expected at most ${size}`);
  }
  new Uint8Array(w.memory.buffer, w.numconv_input_ptr(), bytes.length).set(bytes);
  return bytes.length;
}

/**
 * @param {unknown} value
 * @param {bigint} min
 * @param {bigint} max
 * @param {string} fits
 * @returns {bigint}
 */
function integer(value, min, max, fits) {
  let big;
  if (typeof value === "bigint") {
    big = value;
  } else if (typeof value === "number" && Number.isSafeInteger(value)) {
    big = BigInt(value);
  } else {
    throw new NumconvError("invalid", "value", "must be a bigint or a safe integer number");
  }
  if (big < min || big > max) {
    throw new NumconvError("overflow", "value", `must fit in ${fits}`);
  }
  return big;
}

/**
 * @param {number} base
 * @returns {number}
 */
function baseArg(base) {
  if (!Number.isInteger(base) || base < 0 || base > 0xffffffff) {
    throw new NumconvError("invalid", "base", "must be an integer from 2 to 36");
  }
  return base;
}

/**
 * @param {Exports} w
 * @param {number} code
 * @returns {string}
 */
function text(w, code) {
  return decoder.decode(check(w, code));
}

/**
 * @param {Exports} w
 * @param {number} code
 * @returns {bigint}
 */
function i128(w, code) {
  const view = new DataView(check(w, code).slice().buffer);
  return (view.getBigInt64(8, true) << 64n) | view.getBigUint64(0, true);
}

/**
 * @param {bigint} value
 * @returns {[bigint, bigint]}
 */
function halves(value) {
  return [BigInt.asIntN(64, value >> 64n), value & MASK64];
}

/**
 * @param {bigint} value
 * @returns {[bigint, bigint]}
 */
function uhalves(value) {
  return [value >> 64n, value & MASK64];
}

/**
 * @param {number} value
 * @returns {string}
 */
export function writeRoman(value) {
  const w = ready();
  if (!Number.isInteger(value) || value < 0 || value > 0xffffffff) {
    throw new NumconvError("invalid", "value", "must be an integer from 1 to 3999");
  }
  return text(w, w.numconv_write_roman(value));
}

/**
 * @param {string} value
 * @returns {number}
 */
export function parseRoman(value) {
  const w = ready();
  const code = check(w, w.numconv_parse_roman(putText(w, value)));
  return new DataView(code.slice().buffer).getUint16(0, true);
}

/**
 * @param {bigint | number} value
 * @returns {string}
 */
export function writeCardinal(value) {
  const w = ready();
  const [high, low] = halves(integer(value, I128_MIN, I128_MAX, "i128"));
  return text(w, w.numconv_write_cardinal(high, low));
}

/**
 * @param {bigint | number} value
 * @returns {string}
 */
export function writeOrdinal(value) {
  const w = ready();
  const [high, low] = uhalves(integer(value, 0n, U128_MAX, "u128"));
  return text(w, w.numconv_write_ordinal(high, low));
}

/**
 * @param {bigint | number} value
 * @returns {string}
 */
export function writeOrdinalNumber(value) {
  const w = ready();
  const [high, low] = uhalves(integer(value, 0n, U128_MAX, "u128"));
  return text(w, w.numconv_write_ordinal_number(high, low));
}

/**
 * @param {bigint | number} value
 * @param {number} base
 * @returns {string}
 */
export function writeRadix(value, base) {
  const w = ready();
  const [high, low] = halves(integer(value, I128_MIN, I128_MAX, "i128"));
  return text(w, w.numconv_write_radix(high, low, baseArg(base)));
}

/**
 * @param {bigint | number} value
 * @param {number} base
 * @returns {string}
 */
export function writeNegativeRadix(value, base) {
  const w = ready();
  const [high, low] = halves(integer(value, I128_MIN, I128_MAX, "i128"));
  return text(w, w.numconv_write_negative_radix(high, low, baseArg(base)));
}

/**
 * @param {bigint | number} value
 * @returns {string}
 */
export function writeBalancedTernary(value) {
  const w = ready();
  const [high, low] = halves(integer(value, I128_MIN, I128_MAX, "i128"));
  return text(w, w.numconv_write_balanced_ternary(high, low));
}

/**
 * @param {string} value
 * @returns {bigint}
 */
export function parseCardinal(value) {
  const w = ready();
  return i128(w, w.numconv_parse_cardinal(putText(w, value)));
}

/**
 * @param {string} value
 * @param {number} base
 * @returns {bigint}
 */
export function parseRadix(value, base) {
  const w = ready();
  return i128(w, w.numconv_parse_radix(putText(w, value), baseArg(base)));
}

/**
 * @param {string} value
 * @param {number} base
 * @returns {bigint}
 */
export function parseNegativeRadix(value, base) {
  const w = ready();
  return i128(w, w.numconv_parse_negative_radix(putText(w, value), baseArg(base)));
}

/**
 * @param {string} value
 * @returns {bigint}
 */
export function parseBalancedTernary(value) {
  const w = ready();
  return i128(w, w.numconv_parse_balanced_ternary(putText(w, value)));
}
