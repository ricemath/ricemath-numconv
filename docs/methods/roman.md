# Methods: src/roman.rs

## write_roman

Calculates the standard upper case Roman numeral of `value`, 1 to 3999.

Equation: `value = sum n_i s_i`, where the sizes `s_i` are the fixed table 1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1 (texts M, CM, D, CD, C, XC, L, XL, X, IX, V, IV, I).

Steps the code does:
1. A value outside 1 to 3999 gives `InvalidInput`, name `value`.
2. Walk the table from the largest size. While the rest is at least the size, write its text and subtract the size.
3. A write error of the writer gives `Error::Write`.

Definition: The standard form in this crate is the text that this greedy walk writes from the table above. The table contains the six subtractive pairs CM, CD, XC, XL, IX, IV. The form is the definition of the function; the crate does not claim that it is the only historic form. The greedy walk always ends with rest 0, because the last size is 1. Each part repeats at most 3 times (4 is IV, 9 is IX, 40 is XL, 90 is XC, 400 is CD, 900 is CM), and M repeats at most 3 times for 3999.

## parse_roman

Calculates the value of a standard Roman numeral.

Steps the code does:
1. Walk the same table from the largest size. While the rest of the text starts with the part, remove it and add its size (checked `u16` addition).
2. After the walk, write the value again with `write_roman` into a matcher that compares each written piece with the start of the text.
3. The text is accepted only if the matcher saw the whole text and nothing more. Otherwise `InvalidInput`, name `text`. Empty text, lower case, and `IIII`, `IC` and `VX` fail.

Definition: The accepted set is exactly the set of texts that `write_roman` writes for 1 to 3999. So the function is the inverse of `write_roman` on that set, and each value has one accepted spelling.
