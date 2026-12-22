# ricemath-numconv

Numbers as text and back: Roman numerals, English words for cardinal and ordinal numbers, and digits in any base from 2 to 36, in a negative base and in balanced ternary. no_std, no allocation.

## Status

Started. Nothing is published. `PLAN.md` lists the functions that follow.

## Example

```rust
use ricemath_numconv::roman::{parse_roman, write_roman};
let mut out = String::new();
write_roman(1994, &mut out).unwrap();
assert_eq!(out, "MCMXCIV");
assert_eq!(parse_roman("MCMXCIV"), Ok(1994));
```

## Functions

- `roman::{write_roman, parse_roman}`
- `parse::parse_cardinal`
- `radix::{write_radix, parse_radix, write_negative_radix, parse_negative_radix, write_balanced_ternary, parse_balanced_ternary}`
- `words::{write_cardinal, write_ordinal, write_ordinal_number}`

## C library

The workspace includes a static and shared C library. See [the C API](docs/c-api.md) for the header, build steps, functions, and a complete example.

## WebAssembly package

The `wasm/` crate builds for `wasm32-unknown-unknown` without wasm-bindgen. `wasm/js/` has the ES module, its types and `package.json` for `@ricemath/numconv`. See [its page](wasm/js/README.md).

## Python package

`python/` has `pyrmathnumconv` for Python 3.10 or later. It calls the C library with
ctypes and bundles it in a wheel. It has no Python dependencies.
See [the Python page](python/README.md) for installation, functions and errors.

## Limits

English only. No currency, no fractions, no other language. Repeating decimals are out (rejected in the 2026-10-19 survey).

## Licence

MIT OR Apache-2.0. See `PROVENANCE.md` for the sources.
