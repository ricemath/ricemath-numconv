Read the project plan and permitted sources before changes.
Reproduce the fraction replay failure and inspect the float reference semantics.
Tighten test assertions to one ULP and use only generator output for oracle data.
Run focused Rust tests and the project gate; record evidence and any limits.
Reproduced nearest_multiples_replay: the strict oracle expects a nonzero residual but the library returns zero. The latest request permits fixing code; preserve all oracle fixtures and compute the residual before float conversion.
