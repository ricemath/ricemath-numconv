Plan: add wasm/js/test/fresh.mjs (writeFraction, bestFractionExact on fresh_points.tsv rows; Write error -> kind other via faked wasm exports), python test for status 5 -> NumconvError, capi test for INTERNAL=5 header.
Why: finding F3 of docs/sverif/report.md. Write error cannot be triggered through public C/wasm exports (buffers fixed), so mapping is tested through stubs.
Wrote fresh.mjs, test_binding_gaps.py, capi errors.rs test. Next: run them.
Tests pass locally (py, node, capi). Running gate.
