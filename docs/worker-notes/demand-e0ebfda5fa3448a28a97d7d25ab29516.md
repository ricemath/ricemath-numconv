Plan: port fractions to Go first (translate src/fraction/exact.rs), commit, then Ada/wasm/excel as time allows. Offline.
Go port + tests done (go/fraction.go, go/fraction_test.go), pass. Next: Go docs, commit, then wasm/ada/excel.
- 2026-12-25T03:22:27Z launcher: no commit for 60 s; 211 s elapsed. Files changed so far: docs/worker-notes/demand-e0ebfda5fa3448a28a97d7d25ab29516.md, go/fraction.go, go/fraction_test.go.
Go committed. Writing Ada package Ricemath_Numconv.Fraction (U128/Int128 native) + tests.
- 2026-12-25T03:25:30Z launcher: no commit for 60 s; 395 s elapsed. Files changed so far: ada/src/ricemath_numconv-fraction.adb, ada/src/ricemath_numconv-fraction.ads, ada/tests/fraction_tests.adb, ada/tests/fraction_tests.ads, ada/tests/numconv_suite.adb, docs/worker-notes/demand-e0ebfda5fa3448a28a97d7d25ab29516.md, go/fraction.go, go/fraction_test.go.
Ada fraction package + AUnit tests pass (3 Fraction tests). Next: gnatcheck, wasm, excel, docs.
wasm done (untested at runtime: no wasm32 target). Next excel, docs, changelog.
excel done. Next docs+changelog+gate.
- 2026-12-25T03:31:33Z launcher: no commit for 60 s; 758 s elapsed. Files changed so far: CHANGELOG.md, ada/examples/numconv_example.adb, ada/src/ricemath_numconv-fraction.adb, ada/src/ricemath_numconv-fraction.ads, ada/tests/docs_tests.adb, ada/tests/error_tests.adb, ada/tests/fixture_tests.adb, ada/tests/fraction_tests.adb, ada/tests/fraction_tests.ads, ada/tests/numconv_suite.adb, ada/tests/parse_tests.adb, ada/tests/radix_tests.adb.
- 2026-12-25T03:33:05Z launcher: no commit for 60 s; 850 s elapsed. Files changed so far: CHANGELOG.md, ada/examples/numconv_example.adb, ada/src/ricemath_numconv-fraction.adb, ada/src/ricemath_numconv-fraction.ads, ada/tests/docs_tests.adb, ada/tests/error_tests.adb, ada/tests/fixture_tests.adb, ada/tests/fraction_tests.adb, ada/tests/fraction_tests.ads, ada/tests/numconv_suite.adb, ada/tests/parse_tests.adb, ada/tests/radix_tests.adb.
