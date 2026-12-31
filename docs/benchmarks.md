# Benchmarks and SIMD

## Choice of batch functions

No function is chosen. This library has no plain `f64` function that a user calls for each row of a table.

## Reason

The public functions work on whole numbers, text and exact ratios:

- `write_cardinal`, `write_ordinal` and `write_ordinal_number` turn an integer into words.
- `parse_cardinal` turns words into an integer.
- `write_roman` and `parse_roman` work with Roman numerals.
- `write_radix`, `parse_radix` and the negative radix and balanced ternary forms convert between integers and digit text.
- The fraction functions use integers only. A `f64` is read bit by bit.

Each of these functions makes or reads text. The result has a different length for each input. A batch call that writes into one slice of `f64` does not fit them. The `f64` forms are only inputs to the exact fraction functions. They are not a formula for a table column.

So this task adds no `src/batch.rs`, no `tests/batch.rs`, and no batch call in the C library or the Python package.

## SIMD decision

| Function group | SIMD candidate | Reason |
|---|---|---|
| Words, ordinals | no | Main work is text output and table lookup. |
| Roman numerals | no | Main work is text output with branches. |
| Radix and balanced ternary | no | Main work is integer division with a data-dependent length. |
| Fractions | no | Main work is integer steps with a data-dependent loop. |

No speed was measured in this task. This page states no speed.
