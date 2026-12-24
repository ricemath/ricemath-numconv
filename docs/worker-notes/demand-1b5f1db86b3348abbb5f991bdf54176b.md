Plan: add spec/*.yaml (7 files, 12 public fns), examples/validation_report.rs, docs/validation-report.json, tools/check_specs.py, gate steps after cargo test.
All fixture rows are exact (strings/ints), no scale values, so every record is type exact, worst 0.
- 2026-12-24T21:16:31Z launcher: no commit for 60 s; 193 s elapsed. Files changed so far: docs/validation-report.json, docs/worker-notes/demand-1b5f1db86b3348abbb5f991bdf54176b.md, examples/validation_report.rs, spec/balanced_ternary.yaml, spec/cardinal.yaml, spec/negative_radix.yaml, spec/ordinal.yaml, spec/ordinal_number.yaml, spec/radix.yaml, spec/roman.yaml, tools/check_specs.py, tools/gate.sh.
Done: specs, example, report, checker, gate steps; full gate not run (needs many toolchains); clippy, lint, tests, doc ok.
