# @ricemath/numconv

Numbers as text and back. Roman numerals, English words for cardinal and ordinal numbers, and digits in any base from 2 to 36, in a negative base and in balanced ternary.

The package is WebAssembly with a small JavaScript layer. It has no dependency. It works in Node and in web pages. It is not published yet.

## Install

Build `numconv.wasm` and put it next to `index.js`:

```text
cargo build --release --target wasm32-unknown-unknown -p ricemath-numconv-wasm
cp target/wasm32-unknown-unknown/release/ricemath_numconv_wasm.wasm wasm/js/numconv.wasm
```

Then start the module once, before the first call.

## Example

```js
import { readFileSync } from "node:fs";
import { initSync, writeCardinal, writeRadix, parseRoman } from "./index.js";

initSync(readFileSync(new URL("./numconv.wasm", import.meta.url)));
console.log(writeCardinal(1994n));
console.log(writeRadix(255n, 16));
console.log(parseRoman("MCMXCIV"));
```

Output:

```text
one thousand nine hundred ninety-four
ff
1994
```

In a web page, call `await init()`. It fetches `numconv.wasm` next to the module.

## Values

- Text is a `string`.
- A result that can be above 2^53 is a `bigint`. An input of that kind is a `bigint`; a safe integer `number` is also accepted.
- A Roman numeral value is a `number` from 1 to 3999.
- A function keeps no state between calls, and gives its memory back after each call, also after an error.

## Errors

Each function throws `NumconvError` (it extends `Error`). It has three fields:

- `kind`: `"invalid"` (the input breaks a rule), `"length"` (the text is too long), `"overflow"` (the value does not fit) or `"other"`.
- `argument`: the name of the argument.
- `reason`: the rule that the argument breaks.

```js
try {
  parseRoman("IIII");
} catch (error) {
  console.log(error.kind, error.argument, error.reason);
}
```

The message is `argument: reason`. Text input is at most 2048 bytes of UTF-8.

## Functions

| Function | Result |
| --- | --- |
| `init(source?)`, `initSync(bytes)` | Start the module. |
| `writeRoman(value)` | Roman numeral for 1 to 3999. |
| `parseRoman(text)` | The value of a strict Roman numeral, as a `number`. |
| `writeCardinal(value)` | English cardinal name of an i128 value. |
| `parseCardinal(text)` | The value of the exact form that `writeCardinal` gives (no "and"), as a `bigint`. |
| `writeOrdinal(value)` | English ordinal name of a u128 value, such as "twenty-first". |
| `writeOrdinalNumber(value)` | Ordinal digits of a u128 value, such as "21st". |
| `writeRadix(value, base)` | Digits of an i128 value in base 2 to 36. |
| `parseRadix(text, base)` | The value of digits in base 2 to 36, as a `bigint`. |
| `writeNegativeRadix(value, base)` | Digits in the negative base of size 2 to 36. |
| `parseNegativeRadix(text, base)` | The value of digits in a negative base, as a `bigint`. |
| `writeBalancedTernary(value)` | Balanced ternary with the signs `-`, `0` and `+`. |
| `parseBalancedTernary(text)` | The value of balanced ternary text, as a `bigint`. |

## Licence

MIT OR Apache-2.0.
