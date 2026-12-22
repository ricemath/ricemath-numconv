// Type check of the public types. The gate runs tsc over this file; it is not shipped.
import {
  NumconvError,
  init,
  initSync,
  parseBalancedTernary,
  parseCardinal,
  parseNegativeRadix,
  parseRadix,
  parseRoman,
  writeBalancedTernary,
  writeCardinal,
  writeNegativeRadix,
  writeOrdinal,
  writeOrdinalNumber,
  writeRadix,
  writeRoman,
} from "./index.js";

/** @type {string[]} */
export const texts = [
  writeRoman(4),
  writeCardinal(1n),
  writeOrdinal(2),
  writeOrdinalNumber(3n),
  writeRadix(255n, 16),
  writeNegativeRadix(-2, 2),
  writeBalancedTernary(5),
];
/** @type {bigint[]} */
export const values = [
  parseCardinal("one"),
  parseRadix("ff", 16),
  parseNegativeRadix("11", 2),
  parseBalancedTernary("+-"),
];
/** @type {number} */
export const small = parseRoman("IV");
/** @type {Promise<void>} */
export const started = init();
export const sync = initSync;
try {
  writeRoman(0);
} catch (error) {
  if (error instanceof NumconvError) {
    /** @type {"invalid" | "length" | "overflow" | "other"} */
    const kind = error.kind;
    texts.push(kind, error.argument, error.reason);
  }
}
// @ts-expect-error a Roman numeral value is a number
writeRoman("4");
// @ts-expect-error a parser takes text
parseRoman(4);
// @ts-expect-error the base is a number
writeRadix(1n, "2");
