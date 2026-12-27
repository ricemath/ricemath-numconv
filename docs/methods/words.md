# Methods: src/words.rs

Names are English short scale names, with hyphens in compound tens and no `and`. The tables in the code are: 0 to 19, the tens twenty to ninety, and the scale names thousand to undecillion (10^3 to 10^36).

## write_cardinal

Calculates the English cardinal name of an `i128`.

Steps the code does:
1. For a negative value write `minus ` and use `|value|` as `u128`.
2. Run `number`: for each scale from 10^36 down to 10^3, take `leading = value / size` and `value = value % size`. If `leading` is not zero, write its three digit group, a space and the scale name; write a space when something follows.
3. Write the last three digit group. Zero is written as `zero` only when the whole number is zero.
4. A three digit group writes `<one to nine> hundred`, then a space and the part below 100. A part from 20 to 99 writes the tens word, a hyphen and the unit if it is not zero.
5. The buffer is filled in two passes: the first counts the length, the second copies. A short buffer gives `Length` and stays unchanged.

Range and errors: any `i128`; the largest group is below 10^39 so the scale table is enough. `Length` for a short buffer.

Definition: The name list in the code (the tables named at the top of this file and the rules of steps 1 to 4) is the definition of the function. The crate does not cite a source for the names.

## write_ordinal

Calculates the English ordinal name of a `u128`, for example `twenty-first`.

Steps the code does: the same walk as `write_cardinal`, and only the last word changes. A word `one`, `two`, `three`, `five`, `eight`, `nine`, `twelve` becomes `first`, `second`, `third`, `fifth`, `eighth`, `ninth`, `twelfth`. A word ending in `y` loses it and gets `ieth` (`twentieth`). Any other word gets `th`. The last word may be `hundred` or a scale name (`hundredth`, `millionth`) when nothing follows it.

Range and errors: any `u128`; `Length` for a short buffer.

Definition: The spelling rules in the steps above are the definition of the function. The crate does not cite a source for the spellings.

## write_ordinal_number

Calculates the digits of a `u128` followed by its English ordinal suffix, for example `21st`.

Equation: suffix = `th` if `value mod 100` is 11, 12 or 13; else `st` for last digit 1, `nd` for 2, `rd` for 3; else `th`.

Steps the code does:
1. Find the largest power of ten `place` not above the value.
2. Write each decimal digit from `place` down to 1.
3. Write the suffix by the rule above.

Definition: The suffix rule above is the definition of this function. It is the usual English rule; the crate does not claim a source for it.
