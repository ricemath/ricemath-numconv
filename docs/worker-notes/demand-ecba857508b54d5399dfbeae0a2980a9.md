I will check the named documentation against the public fraction API.
I will update only the requested text and record the checks here.
I will run the project gate to check the documentation change.
The initial check found 11 missing README names. All four target files now have the requested text. The doc insertion also handles the must_use attribute. Next I will check the text and run the gate.
The text checks pass: 26 README names, 14 unit comments and 5 float rules. The spec check, 32 focused Rust tests and 26 doc tests pass; one existing SVERIF test is ignored. A base-text comparison was truncated by the command wrapper; the diff check confirms only Rust doc comments changed. The full gate is running.
The diff has no whitespace errors. The gate passed Rust lint, C lint, wasm replay, Python checks and Java tests. It is running the C# checks; no source change is needed so far.
The C# build has no warnings or errors, and its replay has zero failures. The full gate continues. The four requested documentation files are complete.
The C# package check passed with zero replay failures. The gate continues through the remaining language checks. No change beyond documentation is needed.
The R, Fortran and COBOL checks passed. Workspace tests, package tests, validation-report comparison, specs, bibliography and page checks passed. The gate is checking no_std and the later language steps.
The no_std tests, Rust documentation build, microcontroller build and Perl checks passed. The gate is running Go checks. All requested text remains complete.
The first gate stopped because staticcheck could not write its cache outside the checkout. I will rerun the unchanged gate with XDG_CACHE_HOME under target so its cache is writable.
The gate rerun uses a cache under target. I am waiting for the full result; the focused tests and documentation checks already pass.
The rerun passed the early checks and reached C# again. The Rust diff still contains doc comments only. I will let the gate finish before reporting its result.
The rerun passed the C# package check and continues through the later checks. The cache override is the only change to how the gate is invoked.
The rerun passed Rust, documentation and no_std checks again. It continues through Perl and Go with the writable cache. No further edit is needed.
Go lint passed with zero issues after the cache override. The gate is now running race tests and the remaining language checks. I will record the final exit status.
Go race tests and benchmarks passed. Go cross builds are running. The requested documentation is complete, and the gate remains active.
Go cross builds passed. Ada build, format, lint and proof steps passed, and its tests are running. I am waiting for the remaining gate steps.
All 30 Ada tests passed. MATLAB and Octave checks passed with zero test failures. The gate has reached Excel checks.
Final result: XDG_CACHE_HOME="$PWD/target/cache" tools/gate.sh exited 0 and ended with GATE GREEN. All four criteria pass. The work changes the four requested documentation files and this required notes file; no code or fixture value changed.
