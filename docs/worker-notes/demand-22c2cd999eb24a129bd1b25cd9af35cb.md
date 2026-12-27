I will check the six language pages and their text tests.
I will move build-work text to Technical notes and keep code examples unchanged.
I will run the page check, focused tests, and the project gate.
The initial prose check failed on Ada. I moved test sections and fixed the six pages. No changed text was found in a generator or a test expectation.
The page check and its two Rust tests pass. The gate is running. The preservation check needs to account for footer text already present at the start but absent from the supplied base.
The git display tool shortened base reads. A full read with system git confirms the footers match. The Node assertions pass for prose, headings, footer order, code blocks, value tables, and function names.
The gate has passed Rust lint, C checks, wasm, Python, and Java. It is checking C#. I am reviewing the remaining test-harness prose before the language document tests run.
I moved the remaining example-harness and fixture-check sentences into Technical notes. The page check and focused Rust tests still pass. The source scan found no expectations to change for these sentences.
The final Node checks pass for criteria 1 to 4. The page checker passes for criterion 5. R, Fortran, and COBOL checks passed; the gate continues.
The gate is running its Rust workspace tests. The page edits are complete; no fixture, function, command, or example output changed.
Rust workspace, package, documentation, and no_std checks passed. The gate continues through the remaining language checks.
The first gate stopped because staticcheck used a read-only cache folder. I will rerun with XDG_CACHE_HOME under target so tool caches stay in the writable checkout.
The gate rerun uses the writable cache. The completed page edits remain unchanged while validation runs.
- 2026-12-27T02:26:45Z launcher: no commit for 61 s; 685 s elapsed. Files changed so far: docs/ada.md, docs/c-api.md, docs/excel-xll.md, docs/matlab.md, docs/worker-notes/demand-22c2cd999eb24a129bd1b25cd9af35cb.md, go/README.md, r/README.md.
The rerun has passed Python and Java again and is checking C#. No page changes were needed after the final preservation check.
C# build and fixture replay passed on the rerun. Full-gate validation continues with the writable cache.
The gate rerun passed the binding checks through COBOL and reached Rust tests again. I am waiting for Go and the final language checks.
The rerun passed the page tests, documentation checks, and no_std checks. It is approaching the Go step that used the read-only cache on the first run.
Perl passed all 444 tests. Go staticcheck and lint are running with the writable cache.
Go staticcheck and lint passed with zero issues. The writable cache fixed the first gate failure. The gate is running Go race tests and benchmarks.
- 2026-12-27T02:32:29Z launcher: no commit for 60 s; 1030 s elapsed. Files changed so far: docs/ada.md, docs/c-api.md, docs/excel-xll.md, docs/matlab.md, docs/worker-notes/demand-22c2cd999eb24a129bd1b25cd9af35cb.md, go/README.md, r/README.md.
Go race tests, document example tests, and benchmarks passed. The gate is running cross builds before Ada, MATLAB, Excel, and XLL checks.
Go cross builds passed. Ada build, format, and lint checks passed. Ada proof checks are running.
Ada passed all 30 tests, including the document example check. MATLAB/Octave passed with zero test failures. The gate is checking Excel before XLL.
Excel passed all 20 tests and its build. XLL passed its build and lint checks. Its Wine harness is running after a display socket path warning.
Finished: the gate exited 0 with GATE GREEN. The XLL harness passed 247 checks with zero failures. All six criteria have passing checks; only the six pages and this required note changed.
