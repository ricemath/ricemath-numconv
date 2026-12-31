// Helpers of the number forms: single precision and exact ratios.
import { NumconvError } from "./index.js";

const I64_MIN = -(1n << 63n);
const I64_MAX = (1n << 63n) - 1n;

/** @typedef {{ num: bigint, den: bigint }} Ratio */

/**
 * Rounds a number to single precision. A finite value above the range of f32 is an error.
 * @param {unknown} x
 * @returns {number}
 */
export function f32(x) {
  if (typeof x !== "number") {
    throw new NumconvError("invalid", "x", "must be a number");
  }
  const rounded = Math.fround(x);
  if (Number.isFinite(x) && !Number.isFinite(rounded)) {
    throw new NumconvError("overflow", "x", "value does not fit f32");
  }
  return rounded;
}

/**
 * @param {unknown} value
 * @returns {bigint}
 */
function part(value) {
  if (typeof value !== "bigint") {
    throw new NumconvError("invalid", "x", "ratio parts must be bigint");
  }
  if (value < I64_MIN || value > I64_MAX) {
    throw new NumconvError("overflow", "x", "ratio part must fit in 64 bits");
  }
  return value;
}

/**
 * @param {bigint} a
 * @param {bigint} b
 * @returns {bigint}
 */
function gcd(a, b) {
  while (b !== 0n) [a, b] = [b, a % b];
  return a < 0n ? -a : a;
}

/**
 * @param {bigint} value
 * @returns {number}
 */
function bitLength(value) {
  return value === 0n ? 0 : value.toString(2).length;
}

/**
 * Converts a bigint or a { num, den } ratio to the nearest double (ties to even).
 * An integer that f64 cannot hold exactly is an error.
 * @param {unknown} x
 * @returns {number}
 */
export function ratioReal(x) {
  let num;
  let den;
  if (typeof x === "bigint") {
    num = part(x);
    den = 1n;
  } else if (typeof x === "object" && x !== null && "num" in x && "den" in x) {
    num = part(x.num);
    den = part(x.den);
  } else {
    throw new NumconvError("invalid", "x", "must be a bigint or { num, den }");
  }
  if (den === 0n) {
    throw new NumconvError("invalid", "x", "denominator must not be zero");
  }
  if (den < 0n) [num, den] = [-num, -den];
  const g = gcd(num, den);
  num /= g;
  den /= g;
  const magnitude = num < 0n ? -num : num;
  if (den === 1n) {
    let zeros = 0;
    while (magnitude !== 0n && ((magnitude >> BigInt(zeros)) & 1n) === 0n) zeros += 1;
    if (bitLength(magnitude) > 53 + zeros) {
      throw new NumconvError("invalid", "x", "integer is not exact in f64");
    }
    return Number(num);
  }
  if (magnitude === 0n) return 0;
  // Scale so the quotient has at least 55 bits, keep a sticky bit, then let Number round once.
  const shift = Math.max(0, 56 + bitLength(den) - bitLength(magnitude));
  const scaled = magnitude << BigInt(shift);
  let q = scaled / den;
  if (scaled % den !== 0n) q |= 1n;
  const value = Number(q) * 2 ** -shift;
  return num < 0n ? -value : value;
}

/**
 * @param {{ num: bigint, den: bigint }} fraction
 * @returns {Ratio}
 */
export function fractionRatio(fraction) {
  const { num, den } = fraction;
  if (num < I64_MIN || num > I64_MAX || den > I64_MAX) {
    throw new NumconvError("overflow", "out", "ratio does not fit signed 64-bit fields");
  }
  return { num, den };
}

/**
 * @param {{ whole: bigint, num: bigint, den: bigint }} mixed
 * @returns {Ratio}
 */
export function mixedRatio(mixed) {
  return fractionRatio({ num: mixed.whole * mixed.den + mixed.num, den: mixed.den });
}
