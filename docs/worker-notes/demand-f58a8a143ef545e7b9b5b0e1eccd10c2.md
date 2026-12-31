Continue the C number forms implementation without changing its plan.
Trace the retained Kotlin coverage failure against the generated C API.
Fix the cause, preserve existing functions and fixtures, and run focused tests.
The complete gate belongs to merge tests and will not run in this session.
Confirmed Kotlin, PHP and Swift coverage require documented exclusions for new C forms. C tests were retried with --full because automatic selection passed an invalid Cargo option.
C focused tests pass: 12 generated examples, 8 number-form checks and 4 fixture tests. Kotlin and PHP coverage each pass for 38 exports, with 12 documented exclusions. Formatting and repository lint pass.
Rust clippy and Ruff pass. Kotlin replay passed 4641 integer rows and 1488 fraction rows; error and page checks pass. The C smoke test passes. Swift coverage is compiling with the existing package.
Swift testCoverage passes in 0.038 seconds. All three binding pages pass their focused checks. Moved the exclusion sections before release notes and corrected the stale Kotlin replay note. Work is complete; the full gate remains for merge tests as required.
