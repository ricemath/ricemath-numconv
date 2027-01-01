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
    if label == "numbers-with-an-uncertainty.md":
        # The measured call exists only in Rust. Its examples run through rustdoc.
        if "```python" in text or "```rust\n" not in text:
            reports.append(f"{label}: expected Rust-only measured examples")
        return 0, reports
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
    wrong = good.replace('assert text == "-ff"', 'assert text == "-fe"', 1)
    _, good_reports = check_examples(good, path.name)
    _, wrong_reports = check_examples(wrong, path.name)
    if good == wrong or good_reports or not any("AssertionError" in r for r in wrong_reports):
        print("guide Python self-test failed")
        print("".join(good_reports + wrong_reports))
        return 1
    _, empty_reports = check_examples("```python\n# No calls\n```\n", "empty")
    _, missing_reports = check_examples("No Python fence", "missing")
    if not empty_reports or not missing_reports:
        print("guide Python self-test failed: empty examples passed")
        return 1
    measured = ROOT / "docs/guide/numbers-with-an-uncertainty.md"
    rust_only = measured.read_text(encoding="utf-8")
    _, rust_reports = check_examples(rust_only, measured.name)
    _, absent_reports = check_examples("No Rust fence", measured.name)
    _, extra_reports = check_examples(rust_only + "\n```python\n>>> 1\n1\n```", measured.name)
    if rust_reports or not absent_reports or not extra_reports:
        print("guide self-test failed: Rust-only guide checks")
        return 1
    print("guide Python self-test: wrong result, empty and missing examples rejected")
    print("guide self-test: Rust-only measured guide checked")
    return 0


def main() -> int:
    """Check each guide, or run the checker regression test."""
    if sys.argv[1:] == ["--self-test"]:
        return self_test()
    folder = ROOT / "docs/guide"
    pages = [path for path in sorted(folder.glob("*.md")) if path.name != "index.md"]
    if not 4 <= len(pages) <= 8:
        print("guide examples: need four to eight guides")
        return 1
    reports: list[str] = []
    count = 0
    for path in pages:
        text = path.read_text(encoding="utf-8")
        blocks, faults = check_examples(text, path.name)
        count += blocks
        reports.extend(faults)
    if reports:
        print("".join(reports))
        return 1
    print(f"guide Python examples: {count} blocks passed in {len(pages)} guides")
    return 0


if __name__ == "__main__":
    sys.exit(main())
