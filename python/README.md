# pyrmathnumconv

Convert integers to text and back with the Rust C library.
The package uses ctypes. It has no Python dependencies.
Python 3.10 or later is required. Each wheel contains the shared library.
Both MIT and Apache-2.0 licences are included.

## Install

Until the package is on PyPI, build it from the source.
Rust and Cargo are required. The build uses no network. Run from the repository root:

```sh
cargo build --offline --locked --release -p ricemath-numconv-capi
python3 python/build_backend.py target/python-wheel
python3 -m pip install --no-index --find-links target/python-wheel pyrmathnumconv
```

When the package is on PyPI, this command installs it:

```sh
pip install pyrmathnumconv
```

After the C build, a Python build frontend can also build from `python/pyproject.toml`.
Use `--no-build-isolation` for an offline build.
Install a wheel built for your operating system and architecture.
Rust is not required to use the wheel.

## Example

```python
>>> import pyrmathnumconv as nc
>>> nc.write_cardinal(value=42)
'forty-two'
>>> nc.parse_radix(text='ff', base=16)
255
```

## Errors

Catch `NumconvError`, which is a `ValueError`.
Read `kind`, `name` and `reason` for the error detail.
An overflow raises `NumconvOverflowError`, which is also an `OverflowError`.
C error detail is kept. An overflow from C names the function.
A Python input that cannot fit the C type names the argument.
Buffers and their sizes are handled inside the package.

```python
>>> try:
...     nc.parse_radix(text='2', base=2)
... except nc.NumconvError as error:
...     print(error.kind, error.name)
invalid text
```

## Functions

All integer values and bases are dimensionless. Return values are `str` or `int`.
Names and keyword arguments match Rust. Storage arguments are omitted.

| Function | Result and rule |
|---|---|
| `write_roman(value: int) -> str` | Standard Roman numeral, 1 to 3999. |
| `parse_roman(text: str) -> int` | Read a strict standard Roman numeral. |
| `write_cardinal(value: int) -> str` | English name of a signed 128-bit integer. |
| `parse_cardinal(text: str) -> int` | Read the exact English form from the writer. |
| `write_ordinal(value: int) -> str` | English ordinal name of an unsigned 128-bit integer. |
| `write_ordinal_number(value: int) -> str` | Ordinal digits, such as `21st`. Unsigned 128-bit input. |
| `write_radix(value: int, base: int) -> str` | Signed 128-bit integer in base 2 to 36. |
| `parse_radix(text: str, base: int) -> int` | Read digits in base 2 to 36. |
| `write_negative_radix(value: int, base: int) -> str` | Signed 128-bit integer in base -base; size 2 to 36. |
| `parse_negative_radix(text: str, base: int) -> int` | Read digits in base -base; size 2 to 36. |
| `write_balanced_ternary(value: int) -> str` | Signed 128-bit integer with digits `-`, `0`, `+`. |
| `parse_balanced_ternary(text: str) -> int` | Read balanced ternary. |

English only. No currency or fractions. No iterator functions are needed:
the Rust crate has no `next_` function. Calls can run from multiple threads.

## Check

The repository gate builds a wheel and tests its contents in a temporary folder.
Tests check each public function, run docstring examples, replay the generated
fixtures, check errors and integer bounds, and replay fixtures from four threads.
