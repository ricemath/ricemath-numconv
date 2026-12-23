# C API

Build the C library with Rust 1.85 or later:

```sh
cargo build --offline --release -p ricemath-numconv-capi
cc -std=c99 -I capi/include capi/examples/roman.c \
  target/release/libricemath_numconv_capi.a -ldl -lpthread -lm -o target/capi-example
./target/capi-example
```

These link flags apply to Linux. Use the system libraries for your target on other systems.
The build also makes a shared library and a Rust rlib.
For shared linking, use `-L target/release -lricemath_numconv_capi`.
Set the system library search path to the directory that contains the shared library.
Nothing is published.

The header is `capi/include/ricemath_numconv.h`.
Run `python3 -I tools/gen_capi.py` to generate it from the Rust exports.
The gate checks the header and checks that each public Rust function has an export.

## Types and storage

All functions return `int32_t`. The status is zero on success.
`RmI128` has `int64_t high` and `uint64_t low`.
Its value is `high * 2^64 + low`. This is two's complement, without signed overflow in C.
For example, `{ -1, UINT64_MAX }` means minus one.
`RmU128` has two `uint64_t` fields, `high` and `low`.
Its value is `high * 2^64 + low` without a sign.
These halves describe the value, independent of byte order.
The generic Roman writer uses `uint16_t` for the number and a caller byte buffer for the Rust writer.
There are no generic float functions in this release.

Text inputs are `const uint8_t *input` and `size_t length`.
Length is a byte count. Text must be valid UTF-8. No NUL terminator is required or read.
An embedded NUL is an input byte and is rejected by the parsers.
A null input is rejected even with zero length. Use a valid pointer for empty text.
Input length must be at most `PTRDIFF_MAX`.

Writers take `uint8_t *out`, `size_t size`, and `size_t *needed`.
Size is buffer capacity in bytes. On success, needed is the number of bytes written.
There is no NUL terminator. Bytes after the result stay unchanged.
To get the required size, pass null out, zero size, and a valid needed pointer.
This query succeeds without writing text. A nonnull buffer with zero size is a short buffer.
For a short buffer, the detail contains the required size and needed stays unchanged.

Parser out points to one integer object of the type in the table below.
All nonnull pointers must be aligned and valid for the stated reads or writes.
Writable regions must be disjoint from each other and from inputs.
Pointers must remain valid for the whole call. Concurrent calls must use separate writable storage.
The caller must not modify input bytes during a call.
The library can detect null pointers. It cannot validate other pointer addresses or capacity claims.

The library has no allocation and no thread-local or shared mutable state.
Writers first use a stack buffer, then copy only after all checks pass.
The word buffer has 1024 bytes. An integer has at most 13 three-digit groups.
Each group and scale name takes fewer than 64 bytes, so this buffer covers every supported integer.
No panic can pass through the C boundary. Callers must obey the pointer rules.

## Functions

Each name below has the prefix `rm_numconv_`.
Every writer has the out, size, needed arguments above.
Every parser has the input, length, out arguments above.
Every function has a final optional `RmDetail *detail` argument.
Radix functions have `uint32_t base` after value for writers and after length for parsers.

| Name | Value input or result type | Rule and result |
|---|---|---|
| `write_roman` | `uint16_t` input | Write a value from 1 to 3999 as upper-case subtractive Roman text. |
| `parse_roman` | `uint16_t` result | Read the standard upper-case Roman form from I to MMMCMXCIX. |
| `write_cardinal` | `RmI128` input | Write the English short-scale cardinal name. Negative values start with `minus `. No `and` is used. |
| `parse_cardinal` | `RmI128` result | Read exactly the form of the cardinal writer. Reject noncanonical text and values outside the signed 128-bit range. |
| `write_ordinal` | `RmU128` input | Write the English ordinal name. Only the last word changes from the cardinal form. |
| `write_ordinal_number` | `RmU128` input | Write decimal digits with st, nd, rd, or th. Values ending in 11, 12, or 13 use th. |
| `write_radix` | `RmI128` input | Write base 2 through 36, with digits 0-9 and a-z. Negative values have a leading minus. |
| `parse_radix` | `RmI128` result | Read base 2 through 36. Accept either letter case and leading zeroes. Accept a leading minus, but no plus. |
| `write_negative_radix` | `RmI128` input | Write in base minus base. Base is its positive magnitude, 2 through 36. No sign prefix is used. |
| `parse_negative_radix` | `RmI128` result | Read signless negative-base digits. Accept either letter case and leading zeroes. |
| `write_balanced_ternary` | `RmI128` input | Write digits minus, 0, plus, with values -1, 0, 1. No sign prefix is used. |
| `parse_balanced_ternary` | `RmI128` result | Read only minus, 0, plus. Leading zeroes are accepted. |

The integer values have no physical unit. All text lengths and capacities are byte counts.
Every writer writes zero as a nonempty result, except the Roman writer, which rejects zero.
Every parser rejects empty text. Radix parsers reject invalid digits and signed overflow.

## Errors

| Status | Header constant | Meaning |
|---|---|---|
| 0 | `RM_NUMCONV_OK` | Success. |
| 1 | `RM_NUMCONV_INVALID` | Input breaks a text, value, or base rule. |
| 2 | `RM_NUMCONV_LENGTH` | Output is too short, or input length exceeds the pointer range. |
| 3 | `RM_NUMCONV_OVERFLOW` | The parsed integer does not fit. |
| 4 | `RM_NUMCONV_NULL` | A required pointer is null. |
| 5 | `RM_NUMCONV_INTERNAL` | A conversion failed internally. |

On an error, out and needed stay unchanged. Only detail can change.
On success, detail stays unchanged. Pass null to omit it.
The detail kind matches the returned status.
Argument and reason are immutable static UTF-8 byte pointers with their byte lengths.
They have no NUL terminator. Do not modify or free them.
They remain valid until the library is unloaded.
For length errors on out, expected is the required byte count and found is size.
Other errors use zero for expected and found.
Overflow uses the Rust function name as the argument. Other errors name the failed argument.
Errors are checked in call order. A function need not report all invalid arguments at once.

## Prebuilt archives

You do not need a Rust toolchain to use the C library. Each tag `v*` or `c-v*` publishes archives on the release page.

Each archive has `include/ricemath_numconv.h`, the shared and static library in `lib/`, and the licences. The release has a `SHA256SUMS.txt` file for all archives.

Platforms:

- Linux x86_64 and aarch64 (`.tar.gz`)
- macOS x86_64 and aarch64 (`.tar.gz`)
- Windows x86_64 (`.zip`, with the import library `ricemath_numconv_capi.dll.lib`)
- Windows aarch64 (`.zip`, with the import library `ricemath_numconv_capi.dll.lib`)

Steps:

1. Download the archive for your platform and `SHA256SUMS.txt`.
2. Check it: `sha256sum -c SHA256SUMS.txt --ignore-missing`.
3. Unpack it.
4. Compile with `-I <dir>/include`, and link with `-L <dir>/lib -lricemath_numconv_capi` (shared) or with `<dir>/lib/libricemath_numconv_capi.a -lm -ldl -lpthread` (static, Linux).

## Complete example

This is `capi/examples/roman.c`. The gate checks the source and output.

```c
#include "ricemath_numconv.h"
#include <stdio.h>

int main(void)
{
    uint8_t out[16] = {0};
    size_t needed = 0;
    if (rm_numconv_write_roman(1994, out, sizeof out, &needed, NULL) != 0) {
        return 1;
    }
    if (fwrite(out, 1, needed, stdout) != needed || putchar('\n') == EOF) {
        return 1;
    }
    return 0;
}
```

Output:

```text
MCMXCIV
```

## Fixture results file

The program `wasm/examples/fixture_results.rs` prints the result of the Rust core for each row of `tests/fixtures/values.tsv`. Run it from the repository root:

```sh
cargo run --offline --locked --quiet -p ricemath-numconv-wasm --example fixture_results
```

The other language rows replay the fixtures and compare their results with this output.

Each `R` line has eight fields, separated by tabs:

1. `R`.
2. The type: `f64`, `f32`, or `text` for a function with text or integers only.
3. The function number: the position of the function name in the sorted list of the function names of the fixture file, from 0.
4. `name:case`. When a row has no case name, the case is the line number of the fixture row.
5. The arguments, separated by commas.
6. The results, separated by commas.
7. The C status number. 0 is success.
8. The name of the detail field that the C function sets, or `-`.

A floating-point number is its bits as 16 (`f64`) or 8 (`f32`) hexadecimal digits. An integer is `i` and its decimal digits. A text is `t` and its UTF-8 bytes as hexadecimal digits. A complex number is two numbers. A slice argument is `n` and its length, then its elements. An empty list is `-`.

The last line is `END` and the number of `R` lines. A fixture row that no public Rust function can run is listed by name, with the reason, in the constant `EXCEPTIONS` of the program. That list is empty now. The program ends with a failure status when a result differs from the fixture value.
