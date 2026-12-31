# C library

Build with `cargo build --offline --release -p ricemath-numconv-capi`.
Use `include/ricemath_numconv.h`. See [the C API page](../docs/c-api.md) for storage rules.

## Number types

The plain real-number functions take `double`.
The shared list is `docs/number-forms.tsv`. A `-` means that the form does not exist.
Run `python3 -I tools/gen_capi_number_forms.py` after a list change.
Then run `python3 -I tools/gen_capi.py` to write the header. The gate checks both.
The header gives the full declarations. New forms keep the status and optional detail rules.
All writable outputs stay unchanged on error.

The `_f32` form takes `float`. A real result is also `float`.
It computes with the exact widened input, then rounds a real result once.
Fraction and mixed-number outputs keep the plain integer fields.
For example, `rm_numconv_float_to_fraction_exact_f32(0.5f, &num, &den, NULL)`
returns status 0 and the fraction 1/2 in `RmI128 num` and `RmU128 den`.
A value above the float range becomes infinity on conversion to float. These functions reject it.

The `_ratio` form takes `rm_ratio`, defined as
`struct rm_ratio { int64_t num; int64_t den; }`.
The denominator can be negative on input. It must not be zero.
The output is a reduced `rm_ratio` with a positive denominator.
For example, with `rm_ratio x = {3, 8}` and `rm_ratio out`,
`rm_numconv_best_fraction_ratio(x, 10, &out, NULL)` returns status 0 and `{3, 8}`.
These forms are marked `rounded` in the list. A fractional input rounds once to double.
An integral input must be exact in double, including a ratio that reduces to an integer.
The nearest mixed-number form returns the whole value as one ratio.
For example, `rm_numconv_nearest_fraction_of_ratio((rm_ratio){23, 10}, 16, &out, NULL)`
returns status 0 and `{37, 16}`.
A real error result becomes the exact fraction of its double bits.
The call fails with overflow status 3 if either reduced output field does not fit `int64_t`.
No result is silently rounded to fit a ratio.

The `_i64` form takes `int64_t` for each real input and returns the same type as `_ratio`.
For example, `rm_numconv_best_fraction_i64(3, 10, &out, NULL)` returns status 0 and `{3, 1}`.
This form is necessary because C converts an `int64_t` to double without a message,
even above 2^53. Passing `INT64_C(9007199254740993)` returns invalid status 1.
Passing that integer through a ratio also returns invalid status 1.
An `int32_t` passes to `_i64` with no loss.
For an integral test of a fractional list example, the tests use its numerator.

`write_feet_inches` has no added forms. Its output-buffer entry has no complete
example in the shared list, so each added form is `-` there.
The text, Roman, word, radix and integer-only fraction functions have no added forms.
Their entries have no real-number input or result.
There are no list or array real inputs among the enabled C forms.
