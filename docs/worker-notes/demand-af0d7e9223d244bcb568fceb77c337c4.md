I will read the plan and the existing Blood port before edits.
I will port the parser and words functions and add native parity tests.
I will generate a Rust reference table from embedded inputs and actual calls.
I will run focused checks offline and report any tool limits.
Added parser and words tests first; the expected missing-function check is next to the implementation.
Implemented the parser and three writers with checked two-word arithmetic; running native tests to resolve language details.
Initial Blood tests found normal ownership and error-propagation mistakes; fixed them and reran the suite. No API omissions are needed so far.
Added Rust invalid-input edges, signed limit and power round trips, ordinal endings, unsigned maximum and exhaustive buffer lengths for selected edge values.
Rust example now embeds all applicable fixture inputs, emits actual Rust results and error reason rows, and escapes control characters in text inputs to keep one row per case.
Focused Blood tests now pass all parser cases; fixed a moved-string issue in the exhaustive writer-buffer test. Rust reference coverage test passes.
All 21 native Blood tests pass. Added a cross-package parser/writers import test. mw-test cannot select Blood files, so native Blood checks are direct; Rust focused tests use mw-test.
Blood check and lint pass. The 63,805-row Rust table is generated under target/blood. Repository names, pages and lint checks pass. mw-test also fails for Rust with an unsupported --collect-only option; focused cargo tests are the fallback.
Final: all four functions are ported; 22 Blood tests pass in 4.459 seconds, 11 focused Rust tests pass, and lint/generation/names/pages checks pass. All applicable fixture inputs occur in the 63,805-row build-artifact table. Whole gate, coverage and workspace-wide tests are left to merge tests under the final session rule. No function is omitted and no new compiler fault was found.
