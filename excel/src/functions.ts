import { call, engine } from "./engine.ts";

const MAX_SAFE = Number.MAX_SAFE_INTEGER;

function wholeNumber(value: number, name: string): number {
  if (!Number.isFinite(value) || !Number.isInteger(value) || Math.abs(value) > MAX_SAFE) {
    const Ctor = engine().f64.NumconvError;
    return call((): number => {
      throw new Ctor("invalid", name, "must be a whole number up to 2^53");
    });
  }
  return value;
}

/**
 * Value of the exact English cardinal text, as digit text.
 * @customfunction PARSE_CARDINAL
 * @param text English cardinal name, such as "forty-two".
 * @returns Value as digit text.
 */
export function parseCardinal(text: string): string {
  return call((): string => engine().f64.parseCardinal(text).toString());
}

/**
 * Digits of a whole number in a base.
 * @customfunction WRITE_RADIX
 * @param value Whole number, absolute value up to 2^53.
 * @param base Base, whole number from 2 to 36.
 * @returns Digits as text.
 */
export function writeRadix(value: number, base: number): string {
  const v = wholeNumber(value, "value");
  const b = wholeNumber(base, "base");
  return call((): string => engine().f64.writeRadix(v, b));
}

/**
 * Value of digits in a base, as digit text.
 * @customfunction PARSE_RADIX
 * @param text Digits in the base.
 * @param base Base, whole number from 2 to 36.
 * @returns Value as digit text.
 */
export function parseRadix(text: string, base: number): string {
  const b = wholeNumber(base, "base");
  return call((): string => engine().f64.parseRadix(text, b).toString());
}

/**
 * Digits of a whole number in a negative base.
 * @customfunction WRITE_NEGATIVE_RADIX
 * @param value Whole number, absolute value up to 2^53.
 * @param base Size of the negative base, whole number from 2 to 36.
 * @returns Digits as text.
 */
export function writeNegativeRadix(value: number, base: number): string {
  const v = wholeNumber(value, "value");
  const b = wholeNumber(base, "base");
  return call((): string => engine().f64.writeNegativeRadix(v, b));
}

/**
 * Value of digits in a negative base, as digit text.
 * @customfunction PARSE_NEGATIVE_RADIX
 * @param text Digits in the negative base.
 * @param base Size of the negative base, whole number from 2 to 36.
 * @returns Value as digit text.
 */
export function parseNegativeRadix(text: string, base: number): string {
  const b = wholeNumber(base, "base");
  return call((): string => engine().f64.parseNegativeRadix(text, b).toString());
}

/**
 * Balanced ternary of a whole number, with the signs - 0 +.
 * @customfunction WRITE_BALANCED_TERNARY
 * @param value Whole number, absolute value up to 2^53.
 * @returns Balanced ternary digits as text.
 */
export function writeBalancedTernary(value: number): string {
  const v = wholeNumber(value, "value");
  return call((): string => engine().f64.writeBalancedTernary(v));
}

/**
 * Value of balanced ternary text, as digit text.
 * @customfunction PARSE_BALANCED_TERNARY
 * @param text Balanced ternary digits with the signs - 0 +.
 * @returns Value as digit text.
 */
export function parseBalancedTernary(text: string): string {
  return call((): string => engine().f64.parseBalancedTernary(text).toString());
}

/**
 * Roman numeral of a whole number.
 * @customfunction WRITE_ROMAN
 * @param value Whole number from 1 to 3999.
 * @returns Roman numeral as text.
 */
export function writeRoman(value: number): string {
  const v = wholeNumber(value, "value");
  return call((): string => engine().f64.writeRoman(v));
}

/**
 * Value of a strict Roman numeral.
 * @customfunction PARSE_ROMAN
 * @param text Strict Roman numeral in upper case.
 * @returns Value, whole number from 1 to 3999.
 */
export function parseRoman(text: string): number {
  return call((): number => engine().f64.parseRoman(text));
}

/**
 * English cardinal name of a whole number.
 * @customfunction WRITE_CARDINAL
 * @param value Whole number, absolute value up to 2^53.
 * @returns English cardinal name as text.
 */
export function writeCardinal(value: number): string {
  const v = wholeNumber(value, "value");
  return call((): string => engine().f64.writeCardinal(v));
}

/**
 * English ordinal name of a whole number.
 * @customfunction WRITE_ORDINAL
 * @param value Whole number from 0 to 2^53.
 * @returns English ordinal name as text.
 */
export function writeOrdinal(value: number): string {
  const v = wholeNumber(value, "value");
  return call((): string => engine().f64.writeOrdinal(v));
}

/**
 * Ordinal digits of a whole number, such as "21st".
 * @customfunction WRITE_ORDINAL_NUMBER
 * @param value Whole number from 0 to 2^53.
 * @returns Ordinal digits as text.
 */
export function writeOrdinalNumber(value: number): string {
  const v = wholeNumber(value, "value");
  return call((): string => engine().f64.writeOrdinalNumber(v));
}
