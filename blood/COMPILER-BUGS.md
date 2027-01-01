# Blood compiler and tool reports

This file records faults found by the native port for Blood developers.
It gives small cases so Blood developers can repeat and fix each fault.

No suspected compiler or tool fault was found in the foundation, parser or words port.
No Roman, parser or words function is omitted.
The parser and all three words functions use the existing private `Wide` helpers.
No new wide operation is needed.

Each fault section must contain these parts:

- A complete small source file and its `package.blood`.
- Exact commands, including the memory limit and offline environment.
- `blood --version`, OS and version, and architecture.
- Expected output and the full actual messages.
- A workaround and useful experiments or input sizes.

## Non-fault limitation: 128-bit integer types

Blood 0.0.25 has integer types from 8 through 64 bits.
This is a language limit. It is not a compiler fault.
The Rust word parser and writers use 128-bit integers.
The private `Wide` type uses two 64-bit words in place of those types.
No wide type or helper is exported.

`package.blood`:

```blood
Package { name: "limit", caps: [] }
```

`main.blood`:

```blood
namespace limit
pub fn identity(value: i128) -> i128 { value }
```

Use a fresh copy of these two files in `target/blood/work`.
The copy must have no `.blood` store.
Run each command in a fresh copy:

```sh
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood --version)
(cd target/blood/work && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood check)
```

Version output:

```text
blood 0.0.25 (store vintage #e480e909)
```

OS: Ubuntu 26.04.1 LTS. Kernel: Linux 7.0.0-44-generic.
Architecture: x86_64.
Expected outcome: reject the unknown type `i128`.
Actual diagnostic, with exit code 1:

```text
[load] rejected unbound_name: i128 (main.blood) at main.blood:2:24
 --> main.blood:2:24
  |
2 | pub fn identity(value: i128) -> i128 { value }
```

The tool also printed cache fallback notices. Their paths are omitted here.
The workaround is `Wide { hi: u64, lo: u64 }`.
The source has one function. Native tests cover carry, borrow, signed limits,
unsigned limits, decimal powers, and quotient with remainder.
The failed source is kept out of the Blood workspace.
