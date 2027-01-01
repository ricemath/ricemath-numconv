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
