# Methods: src/fraction/exact.rs

A fraction is a pair `(num: i128, den: u128)` in lowest terms, with `den > 0`. `reduce` divides by the gcd (Euclid algorithm on `u128`). A result that does not fit gives `Overflow`.

## decimal_text_to_fraction

Calculates the exact fraction of a decimal text such as `-12.5e-3`.

Equation: text `s w . f e E` has the value `int(w f) * 10^(E - len(f))`, with sign.

Steps the code does:
1. Read an optional sign. Split at `e` or `E`; the exponent is an optional sign and digits, capped at 1,000,000 while reading.
2. Split the mantissa at `.`. Both parts must be digits; both empty gives `InvalidInput`.
3. Remove trailing zeros of the fraction part. Build `int(w f)` in `u128` with checked arithmetic.
4. Zero gives `(0, 1)`. Remove factors of ten from the integer and add them to the scale.
5. A scale of 0 or more multiplies by `10^scale`; a negative scale gives the denominator `10^-scale`. Reduce.

Derivation: A decimal numeral `w.f` is the integer `int(w f)` divided by `10^len(f)`, by the meaning of place value. The exponent `E` multiplies by `10^E`. So the value is `int(w f) * 10^(E - len(f))`. This is an exact rational; the code only reduces it.

## float_to_fraction_exact

Calculates the exact fraction of a finite `f64`.

Steps the code does:
1. Split the 64 bits into sign, 11 bit exponent field and 52 bit fraction field. A field of all ones (infinity, NaN) gives `InvalidInput`, name `x`.
2. A zero exponent field gives mantissa `fraction` and exponent -1074; else mantissa `fraction + 2^52` and exponent `field - 1075`.
3. Zero gives `(0, 1)`. Remove trailing zero bits of the mantissa and add them to the exponent.
4. A positive exponent shifts the mantissa left (`Overflow` if it does not fit `u128` or `i128`); a negative exponent gives the denominator `2^-e` (`Overflow` above 2^127).

Definition: The value of a finite `f64` in this crate is `(-1)^sign * m * 2^e`, with `m` and `e` from steps 1 and 2 above. This reading of the 64 bits is the definition of the function; the crate does not cite a standard for it. The tests replay it against exact fractions from the oracle.

## best_fraction_exact

Calculates the fraction `p/q` with `q <= max_denominator` that is nearest to `num/den`.

Steps the code does:
1. `max_denominator = 0` gives `InvalidInput`. Reduce the input. If its denominator is within the limit, return it.
2. Else expand `n/d` by the Euclid algorithm into convergents `p_k = a_k p_(k-1) + p_(k-2)`, same for `q`, while `q_k <= max`. Checked arithmetic; `Overflow` on failure.
3. Take `k = floor((max - q_(k-1)) / q_k)`. The candidates are the last convergent `p1/q1` and the semiconvergent `(p0 + k p1)/(q0 + k q1)`.
4. Compare which is nearer to `n/d` with the exact test `d (q0 + 2 k q1) < q1 n` in 256 bit products (`mul_wide`). On a tie the one with the smaller denominator wins.
5. Apply the sign and reduce.

Definition: The result is the fraction `p/q` with `q <= max_denominator` that has the smallest distance to `n/d`; on a tie the smaller denominator wins. This is the definition of the function. The Euclid steps above are the way the code finds it, and the exact integer test in step 4 decides between the two candidates. The tests replay the result against `fractions.Fraction.limit_denominator` rows of the oracle.

## best_fraction

Calculates `best_fraction_exact` for an `f64`: first `float_to_fraction_exact`, then `best_fraction_exact`. Errors of both pass through.

Definition: the composition of the two functions. It is complete only when both are complete.

## best_fraction_text

Calculates `best_fraction_exact` for a decimal text: first `decimal_text_to_fraction`, then `best_fraction_exact`.

Definition: the composition of the two functions. It is complete only when both are complete.

## nearest_fraction_of

Calculates `(whole, num, den)` so that `whole + num/den` is the nearest multiple of `1/denominator` to `x`.

Steps the code does:
1. `denominator = 0` gives `InvalidInput`. Split `x` as in `float_to_fraction_exact` into mantissa `m` and exponent `e`.
2. The product `m * denominator` is scaled by `2^e`. A positive `e` shifts left (`Overflow` if it does not fit). A negative `e` shifts right and rounds half to even on the exact remainder. A shift of 128 or more gives 0.
3. `units = round(|x| * denominator)`. Then `whole = units / denominator`; `num/den` is `units mod denominator` over `denominator`, reduced. The sign goes to `whole` and `num`.

Definition: The result is the multiple of `1/denominator` nearest to `x`, ties to even, with the value of `x` as defined in `float_to_fraction_exact`.

## nearest_fraction_error

Calculates `x - nearest/denominator` as an `f64`, where the nearest value is the one of `nearest_fraction_of`. With `x = m * 2^e` and `k = -e`, the difference is `(m * denominator - units * 2^k) / (2^k * denominator)`. The numerator `m * denominator` is exact in `u128`, so the difference is exact in integers. The code rounds it once to the nearest `f64`, with a tie to the even significand; a result below 2^-1022 rounds to the subnormal grid. For `e >= 0` the error is 0. For `k >= 128` the error is `x`. The sign is the sign of `x - nearest/denominator`. The tests compare with `float(Fraction(x) - n/d)` from `tools/oracle/gen_fraction.py`, at most 1 ulp.

Definition: The result is `x` minus the nearest multiple of `1/denominator` of `nearest_fraction_of`, rounded once to the nearest `f64` from the exact difference.

Gap: as `nearest_fraction_of`.

## write_mixed

Calculates the text of a fraction as a mixed number, for example `-1 3/4`.

Steps the code does: reduce; write `-` for a negative value; write the whole part `n / d` when it is not zero, or when the fraction part is zero; write a space (only if a whole part was written) and `n mod d` `/` `d` when the remainder is not zero. A buffer of 256 bytes holds the text; a short `out` gives `Length`.

Definition: The text form is the definition of the function: `[-]whole[ ]rem/den` with the pieces above.

## write_fraction

Calculates the text `[-]num/den` of the reduced fraction. A denominator of 0 gives `InvalidInput`; a short `out` gives `Length`.

Definition: the text form is the definition of the function.

## parse_fraction

Calculates the fraction of text in one of the forms `[sign]whole`, `[sign]whole num/den`, `[sign]num/den`, or a vulgar fraction character, with or without a whole part before it.

Steps the code does: read the sign; read leading digits as `whole`; the rest is a vulgar character (one of 18 code points in the table of the code) or `num/den` (a zero `den` gives `InvalidInput`). The value is `(whole * den + num) / den` with checked arithmetic, then reduced.

Definition: The table of the 18 vulgar fraction code points and their values is the definition of the function. It is the table in the code and the tests replay each entry.

## is_terminating_decimal

Calculates whether a fraction with denominator `den` has a finite decimal expansion.

Steps the code does: `den = 0` gives false. Remove all factors 2 (trailing zero bits), then all factors 5. True if 1 remains.

Derivation: A fraction `n/d` in lowest terms is a finite decimal if and only if `n/d = m/10^k` for some integers `m` and `k`. That means `d` divides `10^k = 2^k 5^k`, which holds exactly when `d` has no prime factor other than 2 and 5. The function tests `den` itself, so it expects `den` of a fraction in lowest terms.

## decimal_digits_needed

Calculates the number of decimal places of a finite expansion of `n/den`.

Steps the code does: `den = 0` gives `InvalidInput`. Count the factors of 2 (`a`) and of 5 (`b`). Another prime factor gives `InvalidInput`, name `den`. The result is `max(a, b)`.

Derivation: `den = 2^a 5^b`. `den` divides `10^k` exactly when `k >= a` and `k >= b`. So the smallest `k` is `max(a, b)`, and for a fraction in lowest terms no smaller `k` works.

## fraction_to_decimal_text

Calculates the decimal text of `num/den` with `digits` places (0 to 100), and a flag that tells whether the text is exact.

Steps the code does:
1. `den = 0` gives `InvalidInput`; `digits > 100` gives `InvalidInput`, name `digits`.
2. Long division of `|num|`: `whole = |num| / den`, then for each place `rest = rest * 10`, digit `rest / den`, `rest = rest mod den`.
3. `exact` is true when the last `rest` is 0.
4. Round on the last `rest` by `Rounding`: `TowardZero` never rounds up; `HalfUp` rounds up when `2 rest >= den`; `HalfEven` rounds up when `2 rest > den`, or when `2 rest = den` and the last digit (or the whole part when there are 0 places) is odd.
5. Rounding up adds one to the digits with carry; a carry out adds one to `whole`.
6. A `-` is written only when the rounded text is not all zero. A short `out` gives `Length`.

Derivation: By the division of integers, `|num|/den = whole + rest_0/den`. Multiplying the rest by 10 and dividing by `den` gives the next decimal digit, because `rest_(i)/den = (digit_(i+1) + rest_(i+1)/den) / 10`. After `digits` steps the value is the written digits plus `rest/den * 10^-digits`, with `0 <= rest/den < 1`. The three rounding rules are definitions of the three `Rounding` values, applied to this exact remainder.

## write_feet_inches

Calculates the tape-measure text of a length in inches, for example `5' 3 1/2"`.

Steps the code does: `nearest_fraction_of(total_inches, denominator)` gives whole inches, a reduced fraction and its denominator. A `-` is written for a negative input when the result is not zero. If whole inches are 12 or more, write `whole / 12` and `' `. Write `whole mod 12`, then, if the fraction is not zero, a space and `num/den`, then `"`.

Definition: The text layout is the definition of the function. The rounding to the nearest `1/denominator` is that of `nearest_fraction_of`.

## nearest_fraction_error_u

Calculates the rounding residual and its first-order standard deviation.
The denominator is an exact setting. The value comes from `nearest_fraction_error`.

Derivation: For independent inputs the task defines `s^2 = sum (df/dx_i s_i)^2`.
There is one measured input, `x`. Between rounding ties the selected fraction is
constant. Thus the residual is `x - c`, its derivative is 1, and its first-order
standard deviation is the input standard deviation. At a tie the residual jumps.
A slope at that point has no meaning. The tests compare the result with the unit
derivative and reject ties with nonzero input uncertainty.

The slope checks use differences at `x +/- h` and `x +/- h/2`.
For a smooth function, expansion around `x` gives
`wide = f' + f''' h^2/6 + O(h^4)` and
`narrow = f' + f''' h^2/24 + O(h^4)`.
Thus `(4 narrow - wide)/3` cancels the quadratic error.
Left and right estimates must agree within the supplied numerical thresholds.
Eight trial widths decrease by a factor of four, starting at
`0.001 max(abs(x), std_dev)`. These are algorithm settings from the task.
A domain edge can use one-sided estimates.
For this residual the computed standard deviation must also agree with the
known unit derivative within a relative difference of `1e-6`, as required by the
task. This rejects steps that sample the same residual on several rounding
cells. Such steps can otherwise give a false zero slope at large inputs. Failure to find a finite slope gives
`InvalidInput` for `x`. An exact input does not need a slope.
This is a local first-order estimate. It does not describe a distribution that
crosses a rounding tie. Callers can use Monte Carlo for that distribution.

`float_to_fraction_exact`, `best_fraction` and `nearest_fraction_of` return
integer fraction fields. Separate deviations for a numerator and denominator
would not describe uncertainty in the represented rational value.
Their number-form entries give this reason.
