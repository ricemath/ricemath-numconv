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

/** Text of a fraction: "22/7". */
function fractionText(f: { num: bigint; den: bigint }): string {
  return `${f.num.toString()}/${f.den.toString()}`;
}

/** A fraction as a number. The division of two integers is correct to double precision. */
function fractionValue(f: { num: bigint; den: bigint }): number {
  return Number(f.num) / Number(f.den);
}

/** The rounding word of fraction_to_decimal_text; an empty cell means half-even. */
function roundingOf(value: string | undefined): "half-even" | "half-up" | "toward-zero" {
  const word = value === undefined || value === "" ? "half-even" : value;
  if (word === "half-even" || word === "half-up" || word === "toward-zero") {
    return word;
  }
  const Ctor = engine().f64.NumconvError;
  return call((): "half-even" => {
    throw new Ctor("invalid", "rounding", "must be half-even, half-up or toward-zero");
  });
}

/**
 * Exact fraction of a decimal text, such as "0.125".
 * @customfunction DECIMAL_TEXT_TO_FRACTION
 * @param text Decimal number as text, for example "-0.75" or "1.5e-3".
 * @returns Fraction in lowest terms as text, such as "1/8".
 */
export function decimalTextToFraction(text: string): string {
  return call((): string => fractionText(engine().f64.decimalTextToFraction(text)));
}

/**
 * Exact fraction of a number.
 * @customfunction FLOAT_TO_FRACTION_EXACT
 * @param value Finite number.
 * @returns Exact fraction as text, such as "1/2".
 */
export function floatToFractionExact(value: number): string {
  return call((): string => fractionText(engine().f64.floatToFractionExact(value)));
}

/**
 * Fraction nearest to a number with a limited denominator.
 * @customfunction BEST_FRACTION
 * @param value Finite number.
 * @param maxDenominator Largest denominator, whole number from 1 to 2^53.
 * @returns Fraction as text, such as "22/7".
 */
export function bestFraction(value: number, maxDenominator: number): string {
  const m = wholeNumber(maxDenominator, "max_denominator");
  return call((): string => fractionText(engine().f64.bestFraction(value, m)));
}

/**
 * Mixed number nearest to a number with a limited denominator.
 * @customfunction BEST_FRACTION_MIXED
 * @param value Finite number.
 * @param maxDenominator Largest denominator, whole number from 1 to 2^53.
 * @returns Mixed number as text, such as "3 1/7".
 */
export function bestFractionMixed(value: number, maxDenominator: number): string {
  const m = wholeNumber(maxDenominator, "max_denominator");
  return call((): string => {
    const f = engine().f64.bestFraction(value, m);
    return engine().f64.writeMixed(f.num, f.den);
  });
}

/**
 * Numeric value of the fraction nearest to a number with a limited denominator.
 * @customfunction BEST_FRACTION_VALUE
 * @param value Finite number.
 * @param maxDenominator Largest denominator, whole number from 1 to 2^53.
 * @returns Value of the fraction, a number.
 */
export function bestFractionValue(value: number, maxDenominator: number): number {
  const m = wholeNumber(maxDenominator, "max_denominator");
  return call((): number => fractionValue(engine().f64.bestFraction(value, m)));
}

/**
 * Fraction nearest to a ratio of two whole numbers with a limited denominator.
 * @customfunction BEST_FRACTION_EXACT
 * @param num Numerator, whole number, absolute value up to 2^53.
 * @param den Denominator, whole number from 1 to 2^53.
 * @param maxDenominator Largest denominator, whole number from 1 to 2^53.
 * @returns Fraction as text.
 */
export function bestFractionExact(num: number, den: number, maxDenominator: number): string {
  const n = wholeNumber(num, "num");
  const d = wholeNumber(den, "den");
  const m = wholeNumber(maxDenominator, "max_denominator");
  return call((): string => fractionText(engine().f64.bestFractionExact(n, d, m)));
}

/**
 * Fraction nearest to the exact value of a decimal text, with a limited denominator.
 * @customfunction BEST_FRACTION_TEXT
 * @param text Decimal number as text.
 * @param maxDenominator Largest denominator, whole number from 1 to 2^53.
 * @returns Fraction as text.
 */
export function bestFractionText(text: string, maxDenominator: number): string {
  const m = wholeNumber(maxDenominator, "max_denominator");
  return call((): string => fractionText(engine().f64.bestFractionText(text, m)));
}

/**
 * Nearest multiple of 1/denominator, as a mixed number.
 * @customfunction NEAREST_FRACTION_OF
 * @param value Finite number.
 * @param denominator Whole number from 1 to 2^53, for example 16.
 * @returns Mixed number as text, such as "2 5/16".
 */
export function nearestFractionOf(value: number, denominator: number): string {
  const d = wholeNumber(denominator, "denominator");
  return call((): string => {
    const m = engine().f64.nearestFractionOf(value, d);
    return engine().f64.writeMixed(m.whole * m.den + m.num, m.den);
  });
}

/**
 * Number minus its nearest multiple of 1/denominator.
 * @customfunction NEAREST_FRACTION_ERROR
 * @param value Finite number.
 * @param denominator Whole number from 1 to 2^53.
 * @returns Difference, a number.
 */
export function nearestFractionError(value: number, denominator: number): number {
  const d = wholeNumber(denominator, "denominator");
  return call((): number => engine().f64.nearestFractionError(value, d));
}

/**
 * Mixed number text of a ratio of two whole numbers.
 * @customfunction WRITE_MIXED
 * @param num Numerator, whole number, absolute value up to 2^53.
 * @param den Denominator, whole number from 1 to 2^53.
 * @returns Mixed number as text, such as "2 5/16".
 */
export function writeMixed(num: number, den: number): string {
  const n = wholeNumber(num, "num");
  const d = wholeNumber(den, "den");
  return call((): string => engine().f64.writeMixed(n, d));
}

/**
 * Fraction text of a ratio of two whole numbers, in lowest terms.
 * @customfunction WRITE_FRACTION
 * @param num Numerator, whole number, absolute value up to 2^53.
 * @param den Denominator, whole number from 1 to 2^53.
 * @returns Fraction as text, such as "37/16".
 */
export function writeFraction(num: number, den: number): string {
  const n = wholeNumber(num, "num");
  const d = wholeNumber(den, "den");
  return call((): string => engine().f64.writeFraction(n, d));
}

/**
 * Fraction of a text such as "3/4", "2 5/16" or "2½".
 * @customfunction PARSE_FRACTION
 * @param text Fraction or mixed number as text.
 * @returns Fraction in lowest terms as text, such as "37/16".
 */
export function parseFraction(text: string): string {
  return call((): string => fractionText(engine().f64.parseFraction(text)));
}

/**
 * Numeric value of a fraction text such as "2 5/16".
 * @customfunction PARSE_FRACTION_VALUE
 * @param text Fraction or mixed number as text.
 * @returns Value of the fraction, a number.
 */
export function parseFractionValue(text: string): number {
  return call((): number => fractionValue(engine().f64.parseFraction(text)));
}

/**
 * Tells if 1/den has a finite decimal form.
 * @customfunction IS_TERMINATING_DECIMAL
 * @param den Denominator, whole number from 0 to 2^53.
 * @returns TRUE when den has only the prime factors 2 and 5.
 */
export function isTerminatingDecimal(den: number): boolean {
  const d = wholeNumber(den, "den");
  return call((): boolean => engine().f64.isTerminatingDecimal(d));
}

/**
 * Decimal places of 1/den.
 * @customfunction DECIMAL_DIGITS_NEEDED
 * @param den Denominator with only the prime factors 2 and 5, up to 2^53.
 * @returns Number of decimal places.
 */
export function decimalDigitsNeeded(den: number): number {
  const d = wholeNumber(den, "den");
  return call((): number => engine().f64.decimalDigitsNeeded(d));
}

/**
 * Decimal text of a ratio of two whole numbers. The text does not say if it is exact.
 * @customfunction FRACTION_TO_DECIMAL_TEXT
 * @param num Numerator, whole number, absolute value up to 2^53.
 * @param den Denominator, whole number from 1 to 2^53.
 * @param digits Decimal places, whole number from 0 to 100.
 * @param rounding "half-even", "half-up" or "toward-zero". An empty cell means "half-even".
 * @returns Decimal number as text.
 */
export function fractionToDecimalText(
  num: number,
  den: number,
  digits: number,
  rounding: string,
): string {
  const n = wholeNumber(num, "num");
  const d = wholeNumber(den, "den");
  const p = wholeNumber(digits, "digits");
  const mode = roundingOf(rounding);
  return call((): string => engine().f64.fractionToDecimalText(n, d, p, mode).text);
}

/**
 * Feet and inches text of a length in inches, to a fraction of an inch.
 * @customfunction WRITE_FEET_INCHES
 * @param totalInches Length in inches, finite number.
 * @param denominator Whole number from 1 to 2^53, for example 16.
 * @returns Feet and inches as text, such as 2' 5 1/2".
 */
export function writeFeetInches(totalInches: number, denominator: number): string {
  const d = wholeNumber(denominator, "denominator");
  return call((): string => engine().f64.writeFeetInches(totalInches, d));
}
