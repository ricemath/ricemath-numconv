Read the plan and Blood rules before changing support.
Inspect exact arithmetic and shared measured types.
Write native boundary tests before implementing private support.
Run focused checks offline and report unavailable tools.
Existing wide support covers carry, borrow and division. Exact functions also need full products and shifts; uncertainty-only entry point will be marked omitted.
The 36-test native run passed with full products and bit operations. Added measured construction and warning-field tests; next run checks their compilation.
Corrected a Blood spelling error (str rather than String). Native tests and repository checks are running; wide product tests already passed.
All manual repository checks passed. Corrected test ownership of text warnings and added a division reconstruction sweep across the word boundary.
Workspace Rust tests completed with failures in shared_workflows and capi soname; all other targets passed. Re-running those targets to identify environment prerequisites, while the Blood step validates the corrected native tests.
Blood step passed: 39 fresh tests, zero lint findings, 121470 comparison rows and all replay mutations rejected. Workspace failures are missing NOTICE in temporary wheel projects and a shared-library prerequisite; built that prerequisite and recheck SONAME. No compiler faults were found.
Finished: fresh 39-test native run took 7.03 seconds; SONAME tests pass after building the shared library. Four shared_workflows wheel tests still fail because their temporary projects omit python/NOTICE; repair is outside Blood scope. Manual name, page, list, generation, coverage and lint checks passed. Whole gate and cross-language runtime/coverage builds were not run: this task permits focused checks only. No packet-append tests apply. Changes add private numeric support and tests only, plus the required omission marker and these notes.
