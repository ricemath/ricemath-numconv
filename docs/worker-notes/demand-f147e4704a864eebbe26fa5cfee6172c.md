# Worker notes NUMCONV-NEAREST-FRACTION-ERROR-KEEPS-SMALL-ERRORS
- Plan: exact integer difference in src/fraction/exact.rs (nearest_fraction_error), one correctly rounded f64 at the end; tests in tests/ with oracle cases; doc sentence and changelog.
- Ports (go/ada/etc.) and C regeneration probably beyond 40 min; will report as partial if not done.
- Core fix, oracle cases (390 rows), ulp test, doc sentences, changelog done; fraction tests and clippy pass. Running gate to target/gate.log. Ports (go/ada/...) NOT done.
