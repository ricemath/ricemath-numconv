I will read the plan and permitted source rules first.
I will add failing Rust tests for strict cardinal parsing.
I will implement checked parsing and document the public rule.
I will replay fixtures, test round trips, and run the project gate.
The first parser test failed on the missing export. The implementation now passes all four focused tests in 0.44 seconds. Fixtures are unchanged. Next I will run the full gate and fix any lint findings.
