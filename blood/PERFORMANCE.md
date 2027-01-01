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

No library change was tried in this task: it only adds benchmarks, so no before and
after values exist yet.
