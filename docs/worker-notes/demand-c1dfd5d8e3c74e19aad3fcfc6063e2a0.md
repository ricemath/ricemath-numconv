Plan: add wasm/js/test/fresh.mjs (writeFraction, bestFractionExact on fresh_points.tsv rows; Write error -> kind other via faked wasm exports), python test for status 5 -> NumconvError, capi test for INTERNAL=5 header.
Why: finding F3 of docs/sverif/report.md. Write error cannot be triggered through public C/wasm exports (buffers fixed), so mapping is tested through stubs.
Wrote fresh.mjs, test_binding_gaps.py, capi errors.rs test. Next: run them.
Tests pass locally (py, node, capi). Running gate.
- 2026-12-26T23:54:35Z launcher: no commit for 61 s; 230 s elapsed. Files changed so far: capi/tests/errors.rs, docs/worker-notes/demand-c1dfd5d8e3c74e19aad3fcfc6063e2a0.md, python/tests/test_binding_gaps.py, wasm/js/test/fresh.mjs, wasm/js/test/replay.mjs.
- 2026-12-26T23:55:40Z launcher: no commit for 62 s; 294 s elapsed. Files changed so far: capi/tests/errors.rs, docs/worker-notes/demand-c1dfd5d8e3c74e19aad3fcfc6063e2a0.md, python/tests/test_binding_gaps.py, wasm/js/test/fresh.mjs, wasm/js/test/replay.mjs.
- 2026-12-26T23:56:44Z launcher: no commit for 60 s; 359 s elapsed. Files changed so far: capi/tests/errors.rs, docs/worker-notes/demand-c1dfd5d8e3c74e19aad3fcfc6063e2a0.md, python/tests/test_binding_gaps.py, wasm/js/test/fresh.mjs, wasm/js/test/replay.mjs.
- 2026-12-26T23:57:45Z launcher: no commit for 61 s; 420 s elapsed. Files changed so far: capi/tests/errors.rs, docs/worker-notes/demand-c1dfd5d8e3c74e19aad3fcfc6063e2a0.md, python/tests/test_binding_gaps.py, wasm/js/test/fresh.mjs, wasm/js/test/replay.mjs.
- 2026-12-26T23:58:49Z launcher: no commit for 63 s; 484 s elapsed. Files changed so far: capi/tests/errors.rs, docs/worker-notes/demand-c1dfd5d8e3c74e19aad3fcfc6063e2a0.md, python/tests/test_binding_gaps.py, wasm/js/test/fresh.mjs, wasm/js/test/replay.mjs.
