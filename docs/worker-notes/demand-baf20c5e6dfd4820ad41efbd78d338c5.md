Implement the six radix conversions from integer arithmetic.
Read the plan and source rules before reading implementation sources.
Start with failing Rust tests, replay fixtures, and test edge cases.
Run the focused tests and the project gate.
The new fixture and property tests fail on the six missing exports. Use checked magnitude arithmetic to preserve valid boundary values.
All five radix tests pass. They cover every fixture, all bases, signed limits, invalid inputs, overflow, and short buffers. Run the full gate next.
The full gate passed and ended with GATE GREEN. Default and no_std tests, all doc examples, and the microcontroller build passed. Fixtures stayed unchanged. Work is complete.
