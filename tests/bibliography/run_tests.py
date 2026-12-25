"""Tests of tools/bibliography.py on a small sample tree (standard library only).

Run: python3 -I tests/bibliography/run_tests.py
Each test builds a sample in a temporary folder, runs the tool and checks the exit code and message.
"""

from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOL = Path(__file__).resolve().parent.parent.parent / "tools" / "bibliography.py"

WORKS = '[smith2001]\nkind = "paper"\nauthors = ["Smith, A."]\ntitle = "A paper"\nyear = 2001\nchecked = "no"\n'
FUNCS = (
    '["alpha"]\nkind = "definition"\nmethod = "docs/methods/m.md#alpha"\nrefs = []\n\n'
    '["beta"]\nkind = "published"\nmethod = "docs/methods/m.md#beta"\n'
    'refs = [{ work = "smith2001", locator = "p. 3", read = "direct", role = "formula" }]\n'
)
METHODS = "# M\n\n## alpha\n\nDefinition: alpha is one.\n\n## beta\n\nText.\n"
SRC = "pub fn alpha() {}\npub fn beta() {}\n"


def build(root: Path, **over: str) -> None:
    files = {
        "src/m.rs": SRC,
        "docs/bibliography/works.toml": WORKS,
        "docs/bibliography/functions.toml": FUNCS,
        "docs/methods/m.md": METHODS,
        "docs/missing-citations.txt": "",
        "docs/bibliography/first-gaps.txt": "",
    }
    files.update(over)
    for rel, text in files.items():
        path = root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")


def run(root: Path, flag: str) -> tuple[int, str]:
    done = subprocess.run(
        [sys.executable, "-I", str(TOOL), flag, "--root", str(root)],
        capture_output=True,
        text=True,
        check=False,
    )
    return done.returncode, done.stdout + done.stderr


class Sample(unittest.TestCase):
    def setUp(self) -> None:
        self.dir = tempfile.TemporaryDirectory()
        self.root = Path(self.dir.name)

    def tearDown(self) -> None:
        self.dir.cleanup()

    def made(self, **over: str) -> None:
        build(self.root, **over)
        assert run(self.root, "--write")[0] == 0

    def fails(self, text: str) -> None:
        code, out = run(self.root, "--check")
        assert code == 1, out
        assert text in out

    def test_good_sample_passes(self) -> None:
        self.made()
        assert run(self.root, "--check")[0] == 0

    def test_new_function_without_entry_fails_and_names_it(self) -> None:
        self.made()
        (self.root / "src/m.rs").write_text(SRC + "pub fn gamma() {}\n", encoding="utf-8")
        self.fails("gamma: public function has no entry")

    def test_complete_function_in_gap_list_fails(self) -> None:
        self.made(
            **{
                "docs/missing-citations.txt": "alpha\twhy\n",
                "docs/bibliography/first-gaps.txt": "alpha\n",
            }
        )
        self.fails("alpha: function is complete")

    def test_incomplete_function_outside_gap_list_fails(self) -> None:
        funcs = FUNCS.replace('read = "direct"', 'read = "none"').replace('"p. 3"', '"missing"')
        self.made(**{"docs/bibliography/functions.toml": funcs})
        self.fails("beta: function is not complete")

    def test_gap_not_in_first_gaps_fails(self) -> None:
        funcs = FUNCS.replace('read = "direct"', 'read = "none"').replace('"p. 3"', '"missing"')
        self.made(
            **{
                "docs/bibliography/functions.toml": funcs,
                "docs/missing-citations.txt": "beta\twhy\n",
            }
        )
        self.fails("beta: gap name is not in docs/bibliography/first-gaps.txt")

    def test_name_not_in_src_fails(self) -> None:
        self.made(
            **{
                "docs/bibliography/functions.toml": FUNCS
                + '\n["ghost"]\nkind = "definition"\nmethod = "docs/methods/m.md#alpha"\nrefs = []\n'
            }
        )
        self.fails("ghost: name does not exist in src/")

    def test_ref_to_unknown_work_fails(self) -> None:
        self.made(**{"docs/bibliography/functions.toml": FUNCS.replace("smith2001", "nobody1999")})
        self.fails("ref names no work: nobody1999")

    def test_via_without_work_and_missing_heading_fail(self) -> None:
        funcs = FUNCS.replace('read = "direct"', 'read = "via"').replace(
            "m.md#beta", "m.md#nothing"
        )
        self.made(
            **{
                "docs/bibliography/functions.toml": funcs,
                "docs/missing-citations.txt": "beta\twhy\n",
                "docs/bibliography/first-gaps.txt": "beta\n",
            }
        )
        self.fails("read via needs `via`")
        self.fails("method heading is missing")

    def test_direct_ref_without_locator_fails(self) -> None:
        self.made(**{"docs/bibliography/functions.toml": FUNCS.replace('"p. 3"', '""')})
        self.fails("needs a locator")

    def test_written_file_that_differs_fails(self) -> None:
        self.made()
        (self.root / "docs/bibliography/works.bib").write_text("changed\n", encoding="utf-8")
        self.fails("docs/bibliography/works.bib: differs")

    def test_spec_citation_may_not_claim_more_than_register(self) -> None:
        self.made(
            **{
                "spec/s.yaml": 'citations:\n  - source: "x"\n    work: smith2001\n    locator: missing\n    read: direct\n'
            }
        )
        funcs = FUNCS.replace('read = "direct"', 'read = "none"').replace('"p. 3"', '"missing"')
        build(
            self.root,
            **{
                "docs/bibliography/functions.toml": funcs,
                "docs/missing-citations.txt": "beta\twhy\n",
                "docs/bibliography/first-gaps.txt": "beta\n",
                "spec/s.yaml": 'citations:\n  - source: "x"\n    work: smith2001\n    locator: missing\n    read: direct\n',
            },
        )
        run(self.root, "--write")
        self.fails("the register says less")


if __name__ == "__main__":
    unittest.main()
