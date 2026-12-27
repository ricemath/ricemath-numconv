# Methods: src/parse.rs

## parse_cardinal

Calculates the `i128` of a strict English cardinal name, the inverse of `write_cardinal`.

Steps the code does:
1. The text `zero` gives 0. A leading `minus ` sets the negative flag.
2. Split the text on single spaces. Loop: read a group, then read a scale name.
3. A group starts with a word from `one` to `ninety-nine` (the word may be `twenty-one` style with a hyphen; the unit part must be below 10). If the next word is `hundred`, the first word must be 1 to 9; then an optional part below 100 follows.
4. A scale word is looked up in thousand ... undecillion. Scale values must strictly decrease (`InvalidInput` otherwise).
5. The total is built as a negative number with checked subtraction, so `i128::MIN` works. At the end it is negated for a positive text. Any overflow gives `Overflow`, name `parse_cardinal`.
6. Upper case letters, double spaces, `and`, and a missing hyphen give `InvalidInput`, name `text`.

Range and errors: the values of `i128`.

Definition: The accepted set is the set of names that `write_cardinal` writes for each `i128`. The function is the inverse of `write_cardinal` on that set.
