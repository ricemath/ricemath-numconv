# Changelog

## Unreleased

- A review (with `SKYBUILD_REVIEW_BASE` set) runs only the gate steps of the languages that changed (`tools/gate_scope.py`); the merge gate runs every step.

- Check a small path-dependent crate with `default-features = false` for `thumbv7em-none-eabihf` using `cargo check --offline`.

- Add pages, Languages lines and gate steps for Kotlin, PHP, Swift and Visual Basic; the packages are in preparation.

- Fix the shared C library on Linux and macOS: it names itself, so a program that links with it finds it in the folder where it is installed, not in the build folder. Program code and the library functions are unchanged.

- Fix `nearest_fraction_error`: it gave 0 for a small error, for example `nearest_fraction_error(0.3333, 1000000000000)` gave 0 and now gives -1.483257960899209e-17. It was wrong for errors below one unit in the last place of `x`. It is correct from this version on.

- Fix the npm page: its Node examples now import from `@ricemath/numconv` and find `numconv.wasm` through the package, so they run as written after `npm install`. The gate packs the package and runs each example to check it.

- Add `tools/third_party_notices.py`: NOTICE gets the licence texts of the crates that compiled packages contain. The gate runs it with `--check`. The wheel, the npm package and the C archive carry NOTICE with the licence files, and the gate checks the wheel.

- Add the language line, the footer and the user-page mark to each user page, a page for languages under construction, and a new README. `tools/check_pages.py` checks the form of each user page; the Go page is now `go/README.md`.

- Fix the platform test workflow: the Alpine job turns globbing on before it finds the `.crate` file (the flag split had turned it off), and the emulated job registers binfmt emulators and checks that their version is 8 or later before the tests. `tests/platform_tests_workflow.rs` checks both. The other jobs and the crate are unchanged.

- Fix the Python type errors found by `mypy --strict`; the gate now fails, and names mypy, when mypy is missing.

- Add `tools/check_language_functions.py` (with `--self-test`, run by the gate) and `docs/language-coverage.md`: the gate fails when a language folder lacks a function of the C header.

- Add the bibliography register (`docs/bibliography/`, `docs/methods/`, `tools/bibliography.py`) with entries for the 26 functions of fraction, parse, radix, roman and words; 11 are listed as gaps. The gate runs its check. No result changes.

- The gate prints the file, line, column and rule of each gnatcheck finding when the Ada gnatcheck step fails, and deletes an old `gnatcheck.out` before it runs.

- Add the 14 fraction functions to COBOL (direct calls, copybook `RMFRAC.cpy`, replay test and coverage test).

- Add the 12 missing fraction functions to MATLAB/Octave (hand-written gateway entries, generated wrappers, fixture replay and a coverage test of the C header).

- Add the fraction functions to Go, Ada, JavaScript (wasm) and the Excel add-in.

- Add the fraction functions to C#, Java, Perl, R, Fortran, the Excel XLL and MATLAB/Octave (the two writers); wasm follows.

- Add the fraction functions to the C library and to Python (`fractions.Fraction`).

- Add `fraction`: decimals to exact fractions and back, the best fraction with a limited denominator, mixed numbers, tape-measure feet and inches.

- The wheel and release workflows call `platform-wheels.yml` and `platform-tests.yml` of this repository, not workflows of another repository.

- Add `spec/*.yaml` (one file for each public function), `tools/check_specs.py`, `examples/validation_report.rs` and `docs/validation-report.json`; the gate makes the report again and compares it.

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
