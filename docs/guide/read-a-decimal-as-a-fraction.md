# Read a decimal as an exact fraction

Use `decimal_text_to_fraction` to keep the exact decimal value. Use `write_mixed` to show a mixed number.

## Rust

```rust
use ricemath_numconv::{decimal_text_to_fraction, write_mixed};
fn main() -> Result<(), ricemath_numconv::Error> {
    let decimal = "2.375"; // Dimensionless value.
    let (num, den) = decimal_text_to_fraction(decimal)?;
    assert_eq!((num, den), (19, 8));
    let mut out = [0_u8; 160];
    assert_eq!(write_mixed(num, den, &mut out)?, "2 3/8");
    assert!(decimal_text_to_fraction("1/3").is_err());
    Ok(())
}
```

## Python

Install [the Python package](../../python/README.md#install) first.

```python
>>> import pyrmathnumconv as nc
>>> from fractions import Fraction

>>> decimal = "2.375"  # Dimensionless value.
>>> value = nc.decimal_text_to_fraction(decimal)
>>> assert value == Fraction(19, 8)
>>> assert nc.write_mixed(value.numerator, value.denominator) == "2 3/8"
```

## Inputs

| Name | Unit | Range | Outside the range |
|---|---|---|---|
| `text` | none | Decimal with optional sign, point and exponent | `InvalidInput` or `Overflow` |
| `num` | none | `i128::MIN` to `i128::MAX` | Rust type bound; Python overflow |
| `den` | none | Positive `u128` | `InvalidInput` for zero |
| `out` | bytes | Enough space for mixed-number text | `Length` |

## Errors and recovery

For `InvalidInput`, supply decimal text, or use `parse_fraction` for `1/3`.
For `Overflow`, use a fraction whose numerator and denominator fit.
For `Length`, use a larger output buffer.
Python manages the buffer. It raises `NumconvError` or `NumconvOverflowError`.

## Pitfalls

Repeating decimals are not read. A reduced fraction must fit `i128` and `u128`.
Do not convert decimal text to `f32` or `f64` first. That changes the input.
`float_to_fraction_exact` gives the exact stored binary value instead.
Use `best_fraction_text` when the denominator needs a limit.
These examples carry no measurement uncertainty.

## Related

See [`decimal_text_to_fraction`](../pages/functions.md#decimal_text_to_fraction) and
[`write_mixed`](../pages/functions.md#write_mixed).
The [specification](../../spec/fraction.yaml) gives the input rules.
See the [guide index](index.md) for other tasks.
