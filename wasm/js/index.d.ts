export * from "./forms.js";

/** Why a function gave no result. */
export type ErrorKind = "invalid" | "length" | "overflow" | "other";

/** The error of every function: the kind, the argument name and the reason. */
export class NumconvError extends Error {
  constructor(kind: ErrorKind, argument: string, reason: string);
  readonly kind: ErrorKind;
  readonly argument: string;
  readonly reason: string;
}

/** Starts the module from the bytes of numconv.wasm. */
export function initSync(bytes: BufferSource): void;
/** Starts the module. Without a source it fetches numconv.wasm next to the module. */
export function init(source?: BufferSource | Response | Promise<Response> | URL | string): Promise<void>;

/** Roman numeral of 1 to 3999. */
export function writeRoman(value: number): string;
/** Value of a strict Roman numeral. */
export function parseRoman(value: string): number;
/** English cardinal name of an i128 value. */
export function writeCardinal(value: bigint | number): string;
/** English ordinal name of a u128 value. */
export function writeOrdinal(value: bigint | number): string;
/** Ordinal digits such as "21st" of a u128 value. */
export function writeOrdinalNumber(value: bigint | number): string;
/** Digits of an i128 value in a base from 2 to 36. */
export function writeRadix(value: bigint | number, base: number): string;
/** Digits of an i128 value in the negative base of the given size, 2 to 36. */
export function writeNegativeRadix(value: bigint | number, base: number): string;
/** Balanced ternary of an i128 value, with the signs - 0 +. */
export function writeBalancedTernary(value: bigint | number): string;
/** Value of the exact text that writeCardinal gives. */
export function parseCardinal(value: string): bigint;
/** Value of digits in a base from 2 to 36. */
export function parseRadix(value: string, base: number): bigint;
/** Value of digits in a negative base of the given size, 2 to 36. */
export function parseNegativeRadix(value: string, base: number): bigint;
/** Value of balanced ternary text. */
export function parseBalancedTernary(value: string): bigint;
/** A fraction in lowest terms: an i128 numerator and a u128 denominator of at least 1. */
export interface Fraction {
  num: bigint;
  den: bigint;
}
/** The nearest multiple of 1/den: whole part, remainder numerator (sign of the value), denominator. */
export interface MixedFraction {
  whole: bigint;
  num: bigint;
  den: bigint;
}
/** Exact fraction of a decimal text such as "-0.75" or "1.5e-3". */
export function decimalTextToFraction(value: string): Fraction;
/** Exact fraction of a finite double. */
export function floatToFractionExact(x: number): Fraction;
/** Fraction nearest to a double with a denominator of at most maxDenominator (1 to 2^64 - 1). */
export function bestFraction(x: number, maxDenominator: bigint | number): Fraction;
/** Fraction nearest to num/den with a denominator of at most maxDenominator. */
export function bestFractionExact(
  num: bigint | number,
  den: bigint | number,
  maxDenominator: bigint | number,
): Fraction;
/** Fraction nearest to the exact value of a decimal text. */
export function bestFractionText(value: string, maxDenominator: bigint | number): Fraction;
/** Nearest multiple of 1/denominator (ties to even), as whole part and remainder. */
export function nearestFractionOf(x: number, denominator: bigint | number): MixedFraction;
/** x minus its nearest multiple of 1/denominator. */
export function nearestFractionError(x: number, denominator: bigint | number): number;
/** Mixed number text such as "2 5/16". */
export function writeMixed(num: bigint | number, den: bigint | number): string;
/** Fraction text in lowest terms such as "-5/2". */
export function writeFraction(num: bigint | number, den: bigint | number): string;
/** Reads "3/4", "-2 5/16", a vulgar fraction or a whole number. */
export function parseFraction(value: string): Fraction;
/** True when the decimal form of 1/den ends. */
export function isTerminatingDecimal(den: bigint | number): boolean;
/** Decimal places of 1/den; an error when den has a prime factor other than 2 and 5. */
export function decimalDigitsNeeded(den: bigint | number): number;
/** Decimal text of num/den with 0 to 100 places; exact is true when the text is the exact value. */
export function fractionToDecimalText(
  num: bigint | number,
  den: bigint | number,
  digits: number,
  rounding?: "half-even" | "half-up" | "toward-zero",
): { text: string; exact: boolean };
/** Feet and inches text such as 2' 0" of a length in inches. */
export function writeFeetInches(totalInches: number, denominator: bigint | number): string;
