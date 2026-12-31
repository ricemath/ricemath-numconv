I will check the retained C number forms and the reported binding failures.
I will keep the existing plan and public function behavior.
I will fix coverage and generated declarations within the task paths.
I will run focused tests and required lint checks. Merge tests run the full gate.
The C generator check passed. PHP declarations were stale; I regenerated them from the C header. Kotlin already has reasons for all 12 new exports; I am testing the retained fix.
Kotlin coverage passed for 38 header functions and 12 documented exclusions. The first mw-test call added a Python-only option; I will use --full with named Rust test files.
The focused Rust test run passed, including all 12 generated examples, 8 number-form boundary tests and fixture replay. Format, Clippy, lint and Ruff checks passed. I am checking PHP and Kotlin calls against the release C library.
PHP fixture, error and loader tests passed. The PHP page test found that it required methods for documented C-only forms. I changed it to require documented exclusions and to reject exclusions that have a PHP method. Kotlin replay, errors and page tests passed.
The PHP page test now passes both examples. The release C smoke test passed. The full gate remains reserved for merge tests; no whole-gate command was run.
PHP coverage, replay, errors, loader and page checks all passed. I also corrected the replay message to describe the PHP binding, because the C library now has float forms. All requested changes are written. Merge tests must run the full gate.
