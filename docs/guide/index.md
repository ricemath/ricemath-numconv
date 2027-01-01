# Task guides

Choose the task you need to do. Examples use Rust and Python.

- [Write a year as a Roman numeral](write-a-roman-year.md).
- [Spell a number in English](spell-a-number.md).
- [Convert an integer to another base](convert-an-integer-base.md).
- [Read a decimal as an exact fraction](read-a-decimal-as-a-fraction.md).
- [Carry a measurement uncertainty](numbers-with-an-uncertainty.md) (Rust).

## Which function do I need?

| Question or other name | Function and guide |
|---|---|
| How do I print a year or chapter in Roman numerals? | `write_roman`: [write a Roman year](write-a-roman-year.md) |
| How do I read a Roman numeral? | `parse_roman`: [read the standard form](write-a-roman-year.md) |
| How do I turn a count into English words? Number to words? | `write_cardinal`: [spell a number](spell-a-number.md) |
| How do I read English number names? | `parse_cardinal`: [read writer spelling](spell-a-number.md) |
| How do I write binary, octal or hex? Radix conversion? | `write_radix`: [convert an integer base](convert-an-integer-base.md) |
| How do I parse digits in another base? | `parse_radix`: [read base digits](convert-an-integer-base.md) |
| How do I keep a decimal exact? Rational number? | `decimal_text_to_fraction`: [read a decimal as a fraction](read-a-decimal-as-a-fraction.md) |
| How do I print a whole part and a fraction? Mixed number? | `write_mixed`: [write a mixed number](read-a-decimal-as-a-fraction.md) |

For positions, see [`write_ordinal`](../pages/functions.md#write_ordinal).
For measured numbers, see [numbers with an uncertainty](numbers-with-an-uncertainty.md).
For every call, see the [function reference](../pages/functions.md).
