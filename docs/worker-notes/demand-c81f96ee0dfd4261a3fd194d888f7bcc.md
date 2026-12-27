Read the plan and source rules before changing tests.
Check the float tolerance against the fresh oracle values.
Add a failing regression, then limit comparisons to one reference ulp.
Run the focused Rust tests and the declared project gate.
The spacing regression failed with the old formula at zero. The exact binade spacing passes that case. Tightening the fixture replay exposed a library result of zero for 0.3333 where the oracle error is nonzero; source and fixture edits are outside this test-only fix.
