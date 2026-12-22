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
