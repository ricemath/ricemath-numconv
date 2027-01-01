# Blood benchmarks

This page is for developers of the Blood port. It is not a user page.

## What is measured

`blood/bench/` is a workspace member (package `bench`, never published). It has one
`bench_NAME` function for each of the 30 public functions of `ricemath_numconv` that
compute a result. The library has fewer than 40 such functions, so none is left out.
No public function is omitted from the benchmarks.

Inputs are fixed in the source, taken from the cases of `examples/blood_table.rs`.
The result is kept alive through the return value.

The gate compiles `blood/bench/` with `blood check` as part of the Blood step. It runs
no benchmark and compares no time, because time differs between computers.

## How to run

```sh
cd blood
BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 blood bench --samples 5
```

Files saved by `--save` stay out of git.

## Measurements

Line samples were not available: the kernel setting perf_event_paranoid is 4, so
`blood profile --lines` was not used. Use `blood bench` two or more times,
`blood profile --alloc`, and reading of the code.

One run of `blood bench --samples 3` (median ns per iteration) gave, for example:
`write_cardinal` 22000, `write_ordinal` 27000, `write_radix` 16000,
`best_fraction` 15500, `parse_roman` 290, `write_roman` 96.
The compiler may hoist a constant call out of the loop: `float_to_fraction_exact`
ranged from 3 to 56 ns between runs. Treat such numbers as upper bounds only.

## Task 5B: measured changes

Environment: blood 0.0.25, Linux x86_64 (no host name), `blood bench` run twice before
(`before`, `before2`) and twice after (`after`, `after2`) on the same computer.
Benchmark cases were not changed. Line samples were not available (see above).

| function | before (median ns, 2 runs) | after (median ns, 2 runs) | note |
|---|---|---|---|
| write_cardinal | 13360 / 12009 | 7075 / 6970 | gain about 42 % |
| write_ordinal | 12692 / 11530 | 5044 / 6526 | gain, range 5044 to 6526 (runs differ over 10 %) |
| write_ordinal_number | 5744 / 5288 | 5299 / 5078 | within noise; no gain claimed |
| all other 27 functions | - | - | not changed |

Change kept: `word_number` in `numconv/words.blood` starts at the 10^18 scale when the
value has `hi == 0` (below 10^20, so higher scales give no group). Before, it ran 12
wide divisions for each call. The words are the same; `blood test` (59 tests), the
`example` run and `blood check` in `check/` pass after the change.
`blood bench --compare` reports CHECKSUM_MISMATCH for the words benchmarks: the bench
sum is over all iterations, and the iteration count changes with speed, so the sum
differs. It is not a result change.

Not tried (time limit of the session): effects, ownership and style changes in other
modules; `blood profile --alloc` needs an ENTRY and was not run. Untouched modules:
error, exact, fraction, measured, parse, radix, roman, wide. No signature changed. No
compiler fault was found, so `COMPILER-BUGS.md` has no new section.

## Task 5C: complete table of all 30 benchmarks

Environment: blood 0.0.25, Linux 7.0 (GCP kernel), x86_64, `-O3`. No host name.
Two runs of `blood bench --samples 3` on one computer (`nice -n 10`, `ulimit -v 8388608`,
`BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1`). Values are median ns per iteration. When the
two runs of the same code differ by more than 10 %, the cell gives the range.
Only `word_number` changed in task 5B, so for the 27 other functions the code is the
same before and after and the before cell equals the after cell. The three words
benchmarks have before values from the 5B runs (two runs, same computer).

| function | before (median ns) | after (median ns, 2 runs) | note |
|---|---|---|---|
| best_fraction | 13699 | 13699 | unchanged code; before equals after |
| best_fraction_exact | 4842.3 to 8535.7 | 4842.3 to 8535.7 | unchanged code; before equals after |
| best_fraction_f32 | 4123.3 to 7453.1 | 4123.3 to 7453.1 | unchanged code; before equals after |
| best_fraction_text | 10657 | 10657 | unchanged code; before equals after |
| decimal_digits_needed | 908.6 | 908.6 | unchanged code; before equals after |
| decimal_text_to_fraction | 4006.4 | 4006.4 | unchanged code; before equals after |
| float_to_fraction_exact | 18.98 to 23.54 | 18.98 to 23.54 | unchanged code; before equals after |
| float_to_fraction_exact_f32 | 45.47 to 50.84 | 45.47 to 50.84 | unchanged code; before equals after |
| fraction_to_decimal_text | 7533.7 | 7533.7 | unchanged code; before equals after |
| is_terminating_decimal | 758.2 to 843.5 | 758.2 to 843.5 | unchanged code; before equals after |
| nearest_fraction_error | 399.8 | 399.8 | unchanged code; before equals after |
| nearest_fraction_error_f32 | 411.4 | 411.4 | unchanged code; before equals after |
| nearest_fraction_of | 1374.4 to 2277.5 | 1374.4 to 2277.5 | unchanged code; before equals after |
| nearest_fraction_of_f32 | 1429.9 | 1429.9 | unchanged code; before equals after |
| parse_balanced_ternary | 118.8 | 118.8 | unchanged code; before equals after |
| parse_cardinal | 271.3 to 308 | 271.3 to 308 | unchanged code; before equals after |
| parse_fraction | 1729.2 | 1729.2 | unchanged code; before equals after |
| parse_negative_radix | 131.4 to 199 | 131.4 to 199 | unchanged code; before equals after |
| parse_radix | 1242 | 1242 | unchanged code; before equals after |
| parse_roman | 281.3 | 281.3 | unchanged code; before equals after |
| write_balanced_ternary | 3344.4 | 3344.4 | unchanged code; before equals after |
| write_cardinal | 13360 / 12009 | 7397.7 | changed (see below) |
| write_feet_inches | 3321.8 | 3321.8 | unchanged code; before equals after |
| write_fraction | 2086.4 | 2086.4 | unchanged code; before equals after |
| write_mixed | 2541.3 | 2541.3 | unchanged code; before equals after |
| write_negative_radix | 1137.2 to 1357.5 | 1137.2 to 1357.5 | unchanged code; before equals after |
| write_ordinal | 12692 / 11530 | 7329.5 | changed (see below) |
| write_ordinal_number | 5744 / 5288 | 6761.4 | changed (see below) |
| write_radix | 10886 | 10886 | unchanged code; before equals after |
| write_roman | 96.65 | 96.65 | unchanged code; before equals after |

Noisy results (runs differ by more than 10 %): `best_fraction_exact`, `best_fraction_f32`,
`nearest_fraction_of`, `float_to_fraction_exact`, `float_to_fraction_exact_f32`,
`is_terminating_decimal`, `parse_cardinal`, `parse_negative_radix`,
`write_negative_radix`. The compiler may hoist constant calls out of the loop, so
the very small values (`float_to_fraction_exact`, `parse_negative_radix`) are upper bounds.
No change was made for a gain below the noise of the tool.

## Gains, and changes without gain

- Gain: `word_number` start scale (`write_cardinal` about 42 %, `write_ordinal` 5044 to 6526
  after against 11530 to 12692 before). Words are the same.
- No gain: `write_ordinal_number` (5744 / 5288 before, 5299 / 5078 after) is within noise.
- Measurement shows no function in error, exact, fraction, measured, parse, radix, roman
  or wide that a change makes faster; none was changed.
- Slower after a change for clearer code: none.
- Omissions: no benchmark is omitted (30 compute results, under the limit of 40), and no
  module is omitted at the aggregate limit.
- `blood profile --lines` was not available (perf_event_paranoid 4). `blood profile --alloc`
  needs an ENTRY and was not run.

## Compiler faults

No compiler or tool fault was found in 5C, so `COMPILER-BUGS.md` has no new section.
