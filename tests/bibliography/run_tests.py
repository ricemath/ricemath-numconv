"""Tests of tools/bibliography.py on a small sample tree (standard library only).

Run: python3 -I tests/bibliography/run_tests.py
Each test builds a sample in a temporary folder, runs the tool and checks the exit code and message.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import tempfile
import unittest
from pathlib import Path

TOOL = Path(__file__).resolve().parent.parent.parent / "tools" / "bibliography.py"
SPEC = importlib.util.spec_from_file_location("bibliography_tool", TOOL)
assert SPEC is not None
assert SPEC.loader is not None
TOOL_MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(TOOL_MODULE)

WORKS = (
    '[smith2001]\nkind = "paper"\nauthors = ["Smith, A."]\ntitle = "A paper"\n'
    'year = 2001\nchecked = "no"\n'
)
BETA = (
    '["beta"]\nkind = "published"\nmethod = "docs/methods/m.md#beta"\n'
    'refs = [{ work = "smith2001", locator = "p. 3", read = "direct", role = "formula" }]\n'
)
ALPHA = '["alpha"]\nkind = "definition"\nmethod = "docs/methods/m.md#alpha"\nrefs = []\n\n'
FUNCS = ALPHA + BETA
UNREAD = FUNCS.replace('read = "direct"', 'read = "none"').replace('"p. 3"', '"missing"')
METHODS = "# M\n\n## alpha\n\nDefinition: alpha is one.\n\n## beta\n\nText.\n"
SRC = "pub fn alpha() {}\npub fn beta() {}\n"
FUNC_FILE = "docs/bibliography/functions.toml"
GAP_FILE = "docs/missing-citations.txt"
FIRST_FILE = "docs/bibliography/first-gaps.txt"
SPEC_TEXT = (
    'citations:\n  - source: "x"\n    work: smith2001\n    locator: missing\n    read: direct\n'
)


def build(root: Path, over: dict[str, str]) -> None:
    """Write the sample files; `over` replaces some of them."""
    files = (
        {
            "src/m.rs": SRC,
            "docs/bibliography/works.toml": WORKS,
            FUNC_FILE: FUNCS,
            "docs/methods/m.md": METHODS,
            GAP_FILE: "",
            FIRST_FILE: "",
        }
        | over
    )
    for rel, text in files.items():
        path = root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")


def run(root: Path, flag: str) -> tuple[int, str]:
    """Run the tool in this process and return its exit code and output."""
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        code = TOOL_MODULE.main([flag, "--root", str(root)])
    return code, out.getvalue()


class SampleTests(unittest.TestCase):
    """Each test breaks one rule of the sample and expects a named failure."""

    def setUp(self) -> None:
        """Make a temporary folder."""
        self.dir = tempfile.TemporaryDirectory()
        self.root = Path(self.dir.name)

    def tearDown(self) -> None:
        """Remove the temporary folder."""
        self.dir.cleanup()

    def made(self, over: dict[str, str] | None = None) -> None:
        """Build the sample and run --write."""
        build(self.root, over or {})
        assert run(self.root, "--write")[0] == 0

    def fails(self, text: str) -> None:
        """Expect --check to fail with `text` in its output."""
        code, out = run(self.root, "--check")
        assert code == 1, out
        assert text in out, out

    def test_good_sample_passes(self) -> None:
        """Given a good sample, when the check runs, then it passes."""
        self.made()
        assert run(self.root, "--check")[0] == 0

    def test_new_function_without_entry_fails_and_names_it(self) -> None:
        """Given a new public function with no entry, then the check names it."""
        self.made()
        (self.root / "src/m.rs").write_text(SRC + "pub fn gamma() {}\n", encoding="utf-8")
        self.fails("gamma: public function has no entry")

    def test_complete_function_in_gap_list_fails(self) -> None:
        """Given a complete function in the gap list, then the check fails."""
        self.made({GAP_FILE: "alpha\twhy\n", FIRST_FILE: "alpha\n"})
        self.fails("alpha: function is complete")

    def test_incomplete_function_outside_gap_list_fails(self) -> None:
        """Given a function with only a read none ref outside the gap list, then it fails."""
        self.made({FUNC_FILE: UNREAD})
        self.fails("beta: function is not complete")

    def test_gap_not_in_first_gaps_fails(self) -> None:
        """Given a gap name that is not in first-gaps.txt, then the check fails."""
        self.made({FUNC_FILE: UNREAD, GAP_FILE: "beta\twhy\n"})
        self.fails("beta: gap name is not in docs/bibliography/first-gaps.txt")

    def test_name_not_in_src_fails(self) -> None:
        """Given an entry whose name is not in src/, then the check fails."""
        ghost = '\n["ghost"]\nkind = "definition"\nmethod = "docs/methods/m.md#alpha"\nrefs = []\n'
        self.made({FUNC_FILE: FUNCS + ghost})
        self.fails("ghost: name does not exist in src/")

    def test_ref_to_unknown_work_fails(self) -> None:
        """Given a ref that names no work, then the check fails."""
        self.made({FUNC_FILE: FUNCS.replace("smith2001", "nobody1999")})
        self.fails("ref names no work: nobody1999")

    def test_via_without_work_and_missing_heading_fail(self) -> None:
        """Given a via ref with no via key and a missing heading, then both are named."""
        funcs = FUNCS.replace('read = "direct"', 'read = "via"').replace("#beta", "#nothing")
        self.made({FUNC_FILE: funcs, GAP_FILE: "beta\twhy\n", FIRST_FILE: "beta\n"})
        self.fails("read via needs `via`")
        self.fails("method heading is missing")

    def test_direct_ref_without_locator_fails(self) -> None:
        """Given a direct ref with no locator, then the check fails."""
        self.made({FUNC_FILE: FUNCS.replace('"p. 3"', '""')})
        self.fails("needs a locator")

    def test_written_file_that_differs_fails(self) -> None:
        """Given a written file changed by hand, then the check fails."""
        self.made()
        (self.root / "src/m.rs").write_text("// changed\n" + SRC, encoding="utf-8")
        self.fails("src/m.rs: differs")

    def test_check_writes_the_files_that_are_not_in_git(self) -> None:
        """Given a changed works.bib, when --check runs, then it writes the file and passes."""
        self.made()
        bib = self.root / "docs/bibliography/works.bib"
        bib.write_text("changed\n", encoding="utf-8")
        assert run(self.root, "--check")[0] == 0
        assert bib.read_text(encoding="utf-8") != "changed\n"

    def test_spec_citation_may_not_claim_more_than_register(self) -> None:
        """Given a spec citation that says direct while the register says none, then it fails."""
        over = {FUNC_FILE: UNREAD, GAP_FILE: "beta\twhy\n", FIRST_FILE: "beta\n"}
        self.made(over | {"spec/s.yaml": SPEC_TEXT})
        self.fails("the register says less")


if __name__ == "__main__":
    unittest.main()
