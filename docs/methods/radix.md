# Methods: src/radix.rs

All six functions work on `i128` values. Text uses the digits `0-9` and `a-z` (upper case is also read). An output buffer that is too short gives `Length` and stays unchanged.

## write_radix

Calculates the text of an integer `v` in base `b`, 2 to 36.

Equation: `|v| = d_0 + d_1 b + ... + d_(n-1) b^(n-1)`, with `0 <= d_i < b`. A leading `-` is written when `v < 0`.

Steps the code does:
1. Reject a base outside 2 to 36 (`InvalidInput`, name `base`).
2. Set `m = |v|` as `u128`, so `i128::MIN` works.
3. Repeat: push the symbol of `m mod b`, set `m = m / b`; stop when `m = 0`. The loop runs at least once, so 0 gives `0`.
4. Push `-` when `v < 0`.
5. Copy the pushed symbols in reverse order to `out`. The length is known before the copy, so a short buffer fails first.

Range and errors: any `i128`. `InvalidInput` for the base, `Length` for a short buffer. At most 129 symbols are needed (base 2, with sign); more would give `Overflow`.

Derivation: Division with remainder gives `m = b q + r` with `0 <= r < b`. The remainder `r` is `d_0`. Apply the same step to `q`. Each step cuts `m` by at least a factor 2, so the loop ends. The digits then satisfy the equation above, and they are unique because `d_0 = m mod b` is fixed at each step.

## parse_radix

Calculates the integer of a text in base `b`, 2 to 36.

Equation: `m = (...((d_0 b + d_1) b + d_2) ...) b + d_(n-1)`, read from the first digit. This is the form of Horner for the sum in `write_radix`.

Steps the code does:
1. Reject a base outside 2 to 36.
2. Remember a leading `-` and remove it. Empty digits give `InvalidInput`, name `text`. A `+`, a space or a separator is not a digit and gives the same error.
3. For each byte: find its digit value; a value not below the base is an error. Set `m = m b + d` with checked `u128` arithmetic (`Overflow` when it does not fit).
4. Make the signed result. A magnitude of 2^127 is valid only with `-` (it is `i128::MIN`); any other magnitude above `i128::MAX` is `Overflow`.

Derivation: Start from `m = sum d_i b^(n-1-i)`. Group it by powers of `b`: `m_k = m_(k-1) b + d_k`, `m_0 = 0`. The last `m_k` equals `m`. Checked arithmetic makes the result exact or an error.

## write_negative_radix

Calculates the text of an integer `v` in base `-b`, `b` from 2 to 36. There is no sign character.

Equation: `v = d_0 + d_1 (-b) + d_2 (-b)^2 + ...`, with `0 <= d_i < b`.

Steps the code does:
1. Reject a base outside 2 to 36.
2. Repeat: `r = v mod_euclid b` (always 0 to b-1), push the symbol of `r`, set `v = -(v div_euclid b)`; stop when `v = 0`.
3. Copy the symbols in reverse order to `out`.

Range and errors: any `i128`; `InvalidInput` for the base; `Length` for a short buffer.

Derivation: Write `v = b q + r` with `0 <= r < b` (Euclid division). Then `v = r + (-b)(-q)`. So `r` is the lowest digit and the rest is `-q`, the value to write next. `|q| <= |v| / b`, so `|v|` falls and the loop ends. Each integer has exactly one such text, because `r = v mod b` is forced at each step.

## parse_negative_radix

Calculates the integer of a text in base `-b`.

Equation: Horner form `v_k = v_(k-1) (-b) + d_k`, `v_0 = 0`.

Steps the code does:
1. Reject a base outside 2 to 36; empty text gives `InvalidInput`.
2. For each byte: find the digit (error when not below the base) and apply `v = v (-b) + d` with `step`. `step` works on magnitudes in `u128` and a sign flag, so intermediate values near `i128::MIN` do not overflow by mistake. It gives `Overflow` when the value does not fit.

Derivation: the sum `v = sum d_i (-b)^(n-1-i)` equals the Horner recurrence by grouping, as in `parse_radix`, with the base `-b`.

## write_balanced_ternary

Calculates the balanced ternary text of an integer. Digits are `-` (minus one), `0` and `+` (plus one). There is no sign prefix.

Equation: `v = sum t_i 3^i`, with `t_i` in {-1, 0, 1}.

Steps the code does:
1. Repeat: `r = v mod_euclid 3`, `v = v div_euclid 3`. If `r = 0` push `0`. If `r = 1` push `+`. If `r = 2` push `-` and set `v = v + 1`. Stop when `v = 0`.
2. Copy the symbols in reverse order to `out`.

Range and errors: any `i128`; `Length` for a short buffer.

Derivation: Euclid division gives `v = 3 q + r`, `r` in {0,1,2}. For `r = 2` write `v = 3 (q + 1) - 1`, so the digit is -1 and the rest is `q + 1`. For `r = 0` or `1` the digit is `r` and the rest is `q`. `|rest|` is at most `|v| / 3 + 1`, which is smaller than `|v|` for `|v| >= 2`; for `|v| = 1` the rest is 0. So the loop ends. The digit is forced at each step, so the text is unique.

## parse_balanced_ternary

Calculates the integer of a balanced ternary text.

Equation: Horner form `v_k = 3 v_(k-1) + t_k`, with `t_k` = -1, 0, 1 for `-`, `0`, `+`.

Steps the code does:
1. Empty text gives `InvalidInput`. Any byte other than `-`, `0`, `+` gives the same error.
2. For each byte apply `v = 3 v + t` with the checked `step` (same as in `parse_negative_radix`). `Overflow` when the value does not fit `i128`.

Derivation: same grouping as in `parse_radix`, with base 3 and digits -1, 0, 1.
