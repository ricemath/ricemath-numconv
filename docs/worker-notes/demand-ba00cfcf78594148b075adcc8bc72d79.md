Start: read AGENTS.md, inspect blood/numconv state from task 1, port src/fraction/exact.rs to blood/numconv/exact.blood + tests.
- 2027-01-01T20:43:18Z launcher: no commit for 60 s; 91 s elapsed. Files changed so far: docs/worker-notes/demand-ba00cfcf78594148b075adcc8bc72d79.md.
exact.blood slice written (decimal, float, best_fraction*); running tests
added nearest_fraction_of/error, is_terminating_decimal, decimal_digits_needed; testing
added writers, parse_fraction, fraction_to_decimal_text, write_feet_inches; need compile + tests
all 15 public fns ported (nearest_fraction_error_u excluded); 57 native tests pass; final checks
