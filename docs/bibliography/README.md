# Bibliography register

Every public function shows where its method comes from and how it works inside. A gap stays visible until it is closed.

## Files

- `works.toml`: one table for each work, for example `[brent1973]` (first author and year). Keys: `kind` (paper, book, standard, report, dataset, web, code), `authors` (list), `title`, `year`; when they exist `container`, `volume`, `issue`, `pages`, `publisher`, `edition`, `doi`, `url`; `checked` = where the data were checked and the date, or "no".
- `functions.toml`: one table for each public function, `["name"]` (`["Type::method"]` for a method of a type, `["Type::*"]` for the plain accessors). Keys: `kind`, `method` = `docs/methods/<module>.md#<heading>`, `refs`, `note`, and for `same-as` the key `of`. The key `uses` lists functions that this one calls; it is complete only when they are too.
- `refs` is a list of `{ work, locator, read, via, role }`. `read` is `direct`, `via` (then `via` is the key of the work that was read) or `none`. `role` is formula, algorithm, constants, range or see-also.
- `kind` is published, textbook, derived, definition, algorithm, constants or same-as.
- `docs/methods/<module>.md`: one `## <function>` section for each function that is not same-as.
- `docs/missing-citations.txt`: `name<TAB>reason` for each function that is not complete. `first-gaps.txt`: the names at the start; it only gets shorter.

## Complete

A function is complete when it is:
- `definition` or `derived`, and its method section has a line with `Definition:` or `Derivation:` (the full derivation from stated starting equations; fitted coefficients cannot be derived); or
- another kind with at least one ref that has a locator and `read` direct or via; or
- `same-as` a complete function;

and every function in `uses` is complete.

A work that nobody read has `read = "none"` and `locator = "missing"`. Its function stays in the gap list unless a full derivation makes it `derived`; then the work is see-also.

## Tool

- `python3 -I tools/bibliography.py --write` makes `works.bib`, `docs/pages/bibliography.md`, the `# References` part of each rustdoc, a `Sources` line in `docs/pages/functions.md` and one line in `README.md`.
- `python3 -I tools/bibliography.py --check` fails with the name and what to write. `tools/gate.sh` runs it.
- The tool scans top level `pub fn` in `src/`. A spec citation of a publication has `work: <key>`; its `read` may not say more than the register.
- Tests: `python3 -I tests/bibliography/run_tests.py`.

## Sources rule

See `AGENTS.md`, section 1: only public papers, government publications and open works with a licence that fits MIT OR Apache-2.0. No paid standard. A function whose only named source is a paid standard stays in the gap list with the reason "only a paid standard; closed by the owner's decision of 2026-12-25". No function of this crate is in that case now.
