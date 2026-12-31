# Spell a number in English

Use `write_cardinal` for a number in words. Use `parse_cardinal` to read the same spelling back.

## Rust

```rust
use ricemath_numconv::{parse_cardinal, write_cardinal};
fn main() -> Result<(), ricemath_numconv::Error> {
    let value = -121_i128; // Count; no physical unit.
    let mut out = [0_u8; 256];
    let text = write_cardinal(value, &mut out)?;
    assert_eq!(text, "minus one hundred twenty-one");
    assert_eq!(parse_cardinal(text)?, value);
    assert!(parse_cardinal("one hundred and one").is_err());
    Ok(())
}
```

## Python

Install [the Python package](../../python/README.md#install) first.

```python
>>> import pyrmathnumconv as nc

>>> value = -121  # Count; no physical unit.
>>> text = nc.write_cardinal(value)
>>> assert text == "minus one hundred twenty-one"
>>> assert nc.parse_cardinal(text) == value
```

## Inputs

| Name | Unit | Range | Outside the range |
|---|---|---|---|
| `value` | none | `i128::MIN` to `i128::MAX` | Rust type bound; Python overflow |
| `out` | bytes | Enough space for the full text | `Length` |
| `text` | none | Exact writer spelling, within `i128` | `InvalidInput` or `Overflow` |

## Errors and recovery

For `Length`, use a larger output buffer. The short buffer stays unchanged.
For `InvalidInput`, use the exact writer spelling.
For `Overflow`, use a value that fits `i128`.
Python manages the buffer. It raises `NumconvError` or `NumconvOverflowError`.

## Pitfalls

The spelling uses the English short scale. It has no word “and”.
Hyphens matter. The parser rejects “minus zero” and extra zero groups.
These calls use integers. There is no `f32` conversion.
For a position, use `write_ordinal` or `write_ordinal_number`.

## Related

See [`write_cardinal`](../pages/functions.md#write_cardinal) and
[`parse_cardinal`](../pages/functions.md#parse_cardinal).
The [specification](../../spec/cardinal.yaml) gives the input rules.
See the [guide index](index.md) for other tasks.
