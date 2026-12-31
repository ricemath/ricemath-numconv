# Write a year as a Roman numeral

Use `write_roman` to write a year. Use `parse_roman` to read the standard form back.

## Rust

```rust
use ricemath_numconv::roman::{parse_roman, write_roman};
fn main() -> Result<(), ricemath_numconv::Error> {
    let year = 1994; // Calendar year; no physical unit.
    let mut text = String::new();
    write_roman(year, &mut text)?;
    assert_eq!(text, "MCMXCIV");
    assert_eq!(parse_roman(&text)?, year);
    assert!(parse_roman("IIII").is_err());
    Ok(())
}
```

## Python

Install [the Python package](../../python/README.md#install) first.

```python
>>> import pyrmathnumconv as nc

>>> year = 1994  # Calendar year; no physical unit.
>>> text = nc.write_roman(year)
>>> assert text == "MCMXCIV"
>>> assert nc.parse_roman(text) == year
```

## Inputs

| Name | Unit | Range | Outside the range |
|---|---|---|---|
| `value` | none | Integer, 1 to 3999 | `InvalidInput` |
| `out` | text | A `fmt::Write` destination | `Write` if it fails |
| `text` | none | Standard upper-case numeral, I to MMMCMXCIX | `InvalidInput` |

## Errors and recovery

Use a year in the input range. Zero has no Roman numeral here.
Use upper case and standard spelling. `IIII` and `IC` fail.
Handle `Error::Write` if the text destination fails.
Python raises `NumconvError`. Check the argument named by the error.

## Pitfalls

These calls use integers. There is no `f32` conversion.
The parser rejects lower case and non-standard subtractive forms.

## Related

See [`write_roman`](../pages/functions.md#write_roman) and
[`parse_roman`](../pages/functions.md#parse_roman).
The [specification](../../spec/roman.yaml) gives the input rules.
See the [guide index](index.md) for other tasks.
