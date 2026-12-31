# Convert an integer to another base

Use `write_radix` for binary, octal or hexadecimal digits. Use `parse_radix` to read the digits back.

## Rust

```rust
use ricemath_numconv::{parse_radix, write_radix};
fn main() -> Result<(), ricemath_numconv::Error> {
    let value = -255_i128; // Count; no physical unit.
    let mut out = [0_u8; 160];
    let text = write_radix(value, 16, &mut out)?;
    assert_eq!(text, "-ff");
    assert_eq!(parse_radix(text, 16)?, value);
    assert_eq!(parse_radix("-FF", 16)?, value);
    assert!(parse_radix("0xff", 16).is_err());
    Ok(())
}
```

## Python

Install [the Python package](../../python/README.md#install) first.

```python
>>> import pyrmathnumconv as nc

>>> value = -255  # Count; no physical unit.
>>> text = nc.write_radix(value, 16)
>>> assert text == "-ff"
>>> assert nc.parse_radix(text, 16) == value
>>> assert nc.parse_radix("-FF", 16) == value
```

## Inputs

| Name | Unit | Range | Outside the range |
|---|---|---|---|
| `value` | none | `i128::MIN` to `i128::MAX` | Rust type bound; Python overflow |
| `base` | none | Integer, 2 to 36 | `InvalidInput` |
| `out` | bytes | Enough space for digits and sign | `Length` |
| `text` | none | Optional minus, then digits valid in `base` | `InvalidInput` or `Overflow` |

## Errors and recovery

For `InvalidInput`, check the base and remove prefixes or separators.
For `Overflow`, use an integer that fits `i128`.
For `Length`, use a larger buffer. The short buffer stays unchanged.
Python manages the buffer. It raises `NumconvError` or `NumconvOverflowError`.

## Pitfalls

The writer uses lower case. The parser also accepts upper-case letters.
The parser rejects a plus sign, spaces, separators and empty digits.
Use `ff`, not `0xff`. Zero and `i128::MIN` are valid inputs.
These calls use integers. There is no `f32` conversion.
For base −2, use `write_negative_radix` with magnitude 2.

## Related

See [`write_radix`](../pages/functions.md#write_radix) and
[`parse_radix`](../pages/functions.md#parse_radix).
The [specification](../../spec/radix.yaml) gives the input rules.
See the [guide index](index.md) for other tasks.
