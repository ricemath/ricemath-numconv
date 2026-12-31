"""Run Python examples from every task guide against the built wheel.

Usage: PYTHONPATH=target/assistant-wheel python3 tools/document_examples.py [--self-test]
Rust examples run through rustdoc in tests/doc_examples.rs.
"""

import doctest
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def check_examples(text: str, label: str) -> tuple[int, list[str]]:
    """Execute all Python fences and return their count and failure reports."""
    reports: list[str] = []
    blocks = re.findall(r"(?ms)^```python\n(.*?)^```$", text)
    for number, block in enumerate(blocks, 1):
        test = doctest.DocTestParser().get_doctest(block, {}, label, label, 0)
        if not test.examples:
            reports.append(f"{label}: Python block {number} has no executable examples")
            continue
        runner = doctest.DocTestRunner()
        runner.run(test, out=reports.append)
    if not blocks:
        reports.append(f"{label}: no Python example")
    return len(blocks), reports


def self_test() -> int:
    """Prove that a wrong result in a real guide fails the same example check."""
    path = ROOT / "docs/guide/convert-an-integer-base.md"
    good = path.read_text(encoding="utf-8")
    wrong = good.replace(assert
