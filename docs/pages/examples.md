# Examples from daily work

Each example below has a block of calls. A line has the form `call -> output`.
The test `tests/doc_examples.rs` runs each line. The gate fails when an output differs.

## Example 1: a cheque amount in words

An accounts clerk prints the amount of a cheque. The amount is 1,250 dollars.
The words go on the line "Pay the sum of".

```text
write_cardinal(1250) -> one thousand two hundred fifty
write_cardinal(-40) -> minus forty
```

## Example 2: a year and a place in a race

An editor writes the year of a film in Roman numerals for the credits.
A sports page writes the place of a runner who finished 21st.

```text
write_roman(1994) -> MCMXCIV
parse_roman(MCMXCIV) -> 1994
write_ordinal(21) -> twenty-first
write_ordinal_number(21) -> 21st
```

## Example 3: a length in inches and a register value in hex

A carpenter measures a board of 37 sixteenths of an inch (units: inches).
An embedded engineer reads a register with the value 255 and writes it in base 16 and base 2.

```text
write_mixed(37, 16) -> 2 5/16
write_radix(255, 16) -> ff
write_radix(255, 2) -> 11111111
parse_radix(ff, 16) -> 255
```
