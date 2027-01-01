# Exact numbers in Rust

An exact number has no measurement in it. An integer, an integer fraction,
a number defined by a standard and a mathematical constant are exact.
Round an exact number to the float type one time only.

Apply these rules to new numbers. This check does not correct existing numbers.

 a. Write a fraction as two integers and one division in the float type.
    Write `1.0 / 3.0`, never rounded decimal text.
 b. Combine exact factors before rounding. For example, `(2/3) * (9/4)`
    becomes the one fraction `3/2`.
 c. Use the fewest roundings. For `1/q`, divide by the integer, as in
    `x / 3.0`. For other fractions, multiply by one constant.
 d. Use a product or `powi` for an integer exponent. Use `sqrt` for `1/2`
    and `cbrt` for `1/3`. For another fixed `p/q`, use `pow` with one constant.
 e. Get a mathematical constant from `core::f64::consts` or
    `core::f32::consts`. Otherwise, use one constant with 17 significant
    digits and give its exact formula in a comment. A number defined by
    a standard has all its digits.
 f. Write a power of ten as `1eN`, where N is zero or more. Divide for a
    negative power: write `x / 1e7`.
 g. A measured, fitted or chosen number is not exact. Write it as its
    source prints it, and add a `cited` mark.

## Check and marks

Run `python3 -I tools/check_exact_numbers.py`. The gate runs its self-test
first, then checks the scope. The check accepts a decimal token if its exact
value is an integer or its reduced denominator is a power of two.
It skips comments, strings, raw strings and character literals.
It stops before a line that is `#[cfg(test)]`.

Use these line comments when needed. The mark must start the comment.
Text after each colon is required.

- `// cited: <source>` marks measured, fitted or chosen numbers on that line.
- `// cited-begin: <source>` and `// cited-end` mark such numbers on several lines.
- `// exact-ok: <reason>` marks only an algorithm tolerance or limit.
  Do not use it for a formula number.
- `// exact-ok-begin: <reason>` and `// exact-ok-end` mark only a table of
  mathematical constants under rule e. Give the formula or generator in the reason.

The checker validates the token values and the presence of mark text.
Review must check the source and the permitted use of each mark.
An invalid literal reports its path, line and original spelling.
A scope path that is not a file is an error.

## Scope

`tools/exact_scope.txt` has 9 sorted paths. Each path names a tracked,
hand-written Rust source file. No hand-written source file is out of the scope.
Generated source files stay out of the scope.
A task that adds a source file with new functions adds its path to the scope.
