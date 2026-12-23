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
