// @ricemath/numconv: numbers as text and back. Plain JavaScript values, no wasm-bindgen.

export * from "./forms.js";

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

/**
 * @param {unknown} value
 * @param {string} name
 * @returns {bigint}
 */
function u64(value, name) {
  if (typeof value === "number" && Number.isSafeInteger(value)) value = BigInt(value);
  if (typeof value !== "bigint") {
    throw new NumconvError("invalid", name, "must be a bigint or a safe integer number");
  }
  if (value < 1n || value > MASK64) {
    throw new NumconvError("invalid", name, "must be from 1 to 2^64 - 1");
  }
  return value;
}

/**
 * @param {unknown} x
 * @returns {number}
 */
function double(x) {
  if (typeof x !== "number") {
    throw new NumconvError("invalid", "x", "must be a number");
  }
  return x;
}

/**
 * Arguments of a fraction: the numerator is an i128, the denominator a u128.
 * @param {bigint | number} num
 * @param {bigint | number} den
 * @returns {[bigint, bigint, bigint, bigint]}
 */
function fractionArgs(num, den) {
  const [nh, nl] = halves(integer(num, I128_MIN, I128_MAX, "i128"));
  const [dh, dl] = uhalves(integer(den, 0n, U128_MAX, "u128"));
  return [nh, nl, dh, dl];
}

/**
 * @param {Uint8Array} bytes
 * @param {number} offset
 * @returns {bigint}
 */
function readInt(bytes, offset) {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  return (view.getBigInt64(offset + 8, true) << 64n) | view.getBigUint64(offset, true);
}

/**
 * @param {Uint8Array} bytes
 * @param {number} offset
 * @returns {bigint}
 */
function readUint(bytes, offset) {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  return (view.getBigUint64(offset + 8, true) << 64n) | view.getBigUint64(offset, true);
}

/**
 * @param {Exports} w
 * @param {number} code
 * @returns {{ num: bigint, den: bigint }}
 */
function fractionOf(w, code) {
  const bytes = check(w, code).slice();
  return { num: readInt(bytes, 0), den: readUint(bytes, 16) };
}

/**
 * @param {string} value
 * @returns {{ num: bigint, den: bigint }}
 */
export function decimalTextToFraction(value) {
  const w = ready();
  return fractionOf(w, w.numconv_decimal_text_to_fraction(putText(w, value)));
}

/**
 * @param {number} x
 * @returns {{ num: bigint, den: bigint }}
 */
export function floatToFractionExact(x) {
  const w = ready();
  return fractionOf(w, w.numconv_float_to_fraction_exact(double(x)));
}

/**
 * @param {number} x
 * @param {bigint | number} maxDenominator
 * @returns {{ num: bigint, den: bigint }}
 */
export function bestFraction(x, maxDenominator) {
  const w = ready();
  return fractionOf(w, w.numconv_best_fraction(double(x), u64(maxDenominator, "max_denominator")));
}

/**
 * @param {bigint | number} num
 * @param {bigint | number} den
 * @param {bigint | number} maxDenominator
 * @returns {{ num: bigint, den: bigint }}
 */
export function bestFractionExact(num, den, maxDenominator) {
  const w = ready();
  const [nh, nl, dh, dl] = fractionArgs(num, den);
  return fractionOf(
    w,
    w.numconv_best_fraction_exact(nh, nl, dh, dl, u64(maxDenominator, "max_denominator")),
  );
}

/**
 * @param {string} value
 * @param {bigint | number} maxDenominator
 * @returns {{ num: bigint, den: bigint }}
 */
export function bestFractionText(value, maxDenominator) {
  const w = ready();
  const length = putText(w, value);
  return fractionOf(w, w.numconv_best_fraction_text(length, u64(maxDenominator, "max_denominator")));
}

/**
 * @param {number} x
 * @param {bigint | number} denominator
 * @returns {{ whole: bigint, num: bigint, den: bigint }}
 */
export function nearestFractionOf(x, denominator) {
  const w = ready();
  const bytes = check(w, w.numconv_nearest_fraction_of(double(x), u64(denominator, "denominator"))).slice();
  return { whole: readInt(bytes, 0), num: readInt(bytes, 16), den: readUint(bytes, 32) };
}

/**
 * @param {number} x
 * @param {bigint | number} denominator
 * @returns {number}
 */
export function nearestFractionError(x, denominator) {
  const w = ready();
  const bytes = check(w, w.numconv_nearest_fraction_error(double(x), u64(denominator, "denominator"))).slice();
  return new DataView(bytes.buffer).getFloat64(0, true);
}

/**
 * @param {bigint | number} num
 * @param {bigint | number} den
 * @returns {string}
 */
export function writeMixed(num, den) {
  const w = ready();
  return text(w, w.numconv_write_mixed(...fractionArgs(num, den)));
}

/**
 * @param {bigint | number} num
 * @param {bigint | number} den
 * @returns {string}
 */
export function writeFraction(num, den) {
  const w = ready();
  return text(w, w.numconv_write_fraction(...fractionArgs(num, den)));
}

/**
 * @param {string} value
 * @returns {{ num: bigint, den: bigint }}
 */
export function parseFraction(value) {
  const w = ready();
  return fractionOf(w, w.numconv_parse_fraction(putText(w, value)));
}

/**
 * @param {bigint | number} den
 * @returns {boolean}
 */
export function isTerminatingDecimal(den) {
  const w = ready();
  const [high, low] = uhalves(integer(den, 0n, U128_MAX, "u128"));
  return check(w, w.numconv_is_terminating_decimal(high, low))[0] === 1;
}

/**
 * @param {bigint | number} den
 * @returns {number}
 */
export function decimalDigitsNeeded(den) {
  const w = ready();
  const [high, low] = uhalves(integer(den, 0n, U128_MAX, "u128"));
  const bytes = check(w, w.numconv_decimal_digits_needed(high, low)).slice();
  return new DataView(bytes.buffer).getUint32(0, true);
}

const ROUNDING = { "half-even": 0, "half-up": 1, "toward-zero": 2 };

/**
 * @param {bigint | number} num
 * @param {bigint | number} den
 * @param {number} digits
 * @param {"half-even" | "half-up" | "toward-zero"} [rounding]
 * @returns {{ text: string, exact: boolean }}
 */
export function fractionToDecimalText(num, den, digits, rounding = "half-even") {
  const w = ready();
  const code = ROUNDING[rounding];
  if (code === undefined) {
    throw new NumconvError("invalid", "rounding", "must be half-even, half-up or toward-zero");
  }
  if (!Number.isInteger(digits) || digits < 0 || digits > 100) {
    throw new NumconvError("invalid", "digits", "must be an integer from 0 to 100");
  }
  const bytes = check(w, w.numconv_fraction_to_decimal_text(...fractionArgs(num, den), digits, code)).slice();
  return { text: decoder.decode(bytes.subarray(1)), exact: bytes[0] === 1 };
}

/**
 * @param {number} totalInches
 * @param {bigint | number} denominator
 * @returns {string}
 */
export function writeFeetInches(totalInches, denominator) {
  const w = ready();
  return text(w, w.numconv_write_feet_inches(double(totalInches), u64(denominator, "denominator")));
}
