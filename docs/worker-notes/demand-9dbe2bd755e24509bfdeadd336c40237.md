I will document the uncertainty calls that exist in this checkout.
I will add paired plain and measured examples and check their stated output.
I will use focused tests, including the unpacked crate test, without running the whole gate.
I will keep changes within the guide, tests, links, and gate parts authorized by the packet.
The index contains no symbols, so I used direct source reads. Only Rust has the measured call; existing guide checks need a narrow Rust-only case.
The guide and links are written. The first focused run hit mw-test Rust selection adding an invalid --collect-only flag; I will use its --full option with named tests.
The focused Rust guide suite passes. Examples cover measured and exact inputs, invalid values, and rounding ties; a mutation check now rejects a wrong uncertainty output.
All six focused Rust guide tests and focused Clippy pass. The packaged crate omits doc_examples, and Cargo reports no such test target, as the packet permits.
The Python guide runner and its self-test pass with the built C library. The runner rejects missing Rust examples or a Python fence on the measured-only page.
Final review ties each displayed output to an executable assertion. Six focused Rust tests, Python guide checks, Clippy, Ruff, formatting, and whitespace checks pass. Full gate remains reserved for merge tests; all requested work is written.
