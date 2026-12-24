# Changelog

## Unreleased

- Add the COBOL binding in `cobol/`: copybooks and `CALL` of all 12 C functions for GnuCOBOL 3 or later, a fixture replay test and a user page.

## 0.1.0 - 2026-12-24

- Add the Windows aarch64 C library archive (`aarch64-pc-windows-msvc`, built on `windows-11-arm`) to `c-release.yml`.

- Add the Fortran module `ricemath_numconv` in `fortran/`: iso_c_binding bindings for all 12 functions, an fpm package, a fixture replay test and a user page.

- Add the workflow `c-release.yml`: prebuilt C library archives for Linux, macOS and Windows, built on a `v*` or `c-v*` tag.

- Add `pyrmathnumconv` in `python/`: typed ctypes bindings for all 12 functions,
  a wheel with the C library, structured errors, fixture tests and a user page.

- Add the wasm package `@ricemath/numconv` in `wasm/`: exports without wasm-bindgen, an ES module, types, a Node fixture replay and a user page.

- Add the C library, generated header, fixture replay, C99 test, and C API guide.

- Add positive and negative radix digits and balanced ternary for every `i128`.

- Add strict English cardinal parsing with checked signed bounds.

- Add English cardinal names, ordinal names, and ordinal digits.

- Seed: `roman::{write_roman, parse_roman}`, the error type, the fixtures and the gate.
