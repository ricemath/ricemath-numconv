"""Check language pages against docs/pages/functions.md (standard library only).

Every function in docs/pages/functions.md must have a `###` section with the
same `**In plain words:**` text, or appear on a `Not in this language:` line.
Run:
  python3 -I tools/check_pages.py
  python3 -I tools/check_pages.py --self-test
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FUNCTIONS_DOC = ROOT / "docs/pages/functions.md"
PAGES = (
    "python/README.md",
    "wasm/js/README.md",
    "docs/c-api.md",
    "cobol/README.md",
    "docs/go.md",
    "docs/ada.md",
    "docs/perl.md",
)

_PLAIN_RE = re.compile(r"^\*\*In plain words:\*\*\s*(.+)$")
_NOT_IN_LANG_RE = re.compile(r"^(?:\*\*)?Not in this language:(?:\*\*)?\s*(.+)$", re.IGNORECASE)
_FN_HEADING_RE = re.compile(r"^###\s+`?([A-Za-z][A-Za-z0-9_]*)`?\s*$")


def normalize(name: str) -> str:
    """Normalize a function name across language naming styles."""
    cleaned = name.strip().strip("`").lower()
    cleaned = cleaned.removeprefix("rm_numconv_")
    return cleaned.replace("_", "")


def parse_reference(text: str) -> list[tuple[str, str]]:
    """Extract ordered (name, plain_words) pairs from docs/pages/functions.md."""
    functions: list[tuple[str, str]] = []
    current: str | None = None
    plain: str | None = None

    def flush() -> None:
        if current is not None:
            if plain is None:
                msg = f"reference function {current} has no 'In plain words' line"
                raise ValueError(msg)
            functions.append((current, plain))

    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith("## "):
            flush()
            current = None
            plain = None
            continue
        if line.startswith("### "):
            flush()
            match = re.match(r"^###\s+([a-z][a-z0-9_]*)\s*$", line)
            current = match.group(1) if match else None
            plain = None
            continue
        if current is not None and plain is None:
            match = _PLAIN_RE.match(line)
            if match:
                plain = match.group(1).strip()
    flush()
    return functions


def parse_page(text: str) -> tuple[list[tuple[str, str, str | None]], set[str]]:
    """Return (sections, omitted) from a language documentation page.

    sections is a list of (norm_name, heading_name, plain_words_or_None).
    omitted is the set of normalized names on 'Not in this language:' lines.
    """
    sections: list[tuple[str, str, str | None]] = []
    omitted: set[str] = set()
    current_norm: str | None = None
    current_name: str | None = None
    current_plain: str | None = None
    in_code = False

    def flush() -> None:
        if current_norm is not None and current_name is not None:
            sections.append((current_norm, current_name, current_plain))

    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith("```"):
            in_code = not in_code
            continue
        if in_code:
            continue
        not_match = _NOT_IN_LANG_RE.match(line)
        if not_match:
            items = not_match.group(1).rstrip(".")
            for token in re.findall(r"[A-Za-z][A-Za-z0-9_]*", items):
                omitted.add(normalize(token))
            continue
        if line.startswith("## "):
            flush()
            current_norm = None
            current_name = None
            current_plain = None
            continue
        if line.startswith("### "):
            flush()
            heading = _FN_HEADING_RE.match(line)
            if heading:
                current_name = heading.group(1)
                current_norm = normalize(current_name)
            else:
                current_name = None
                current_norm = None
            current_plain = None
            continue
        if current_norm is not None and current_plain is None:
            match = _PLAIN_RE.match(line)
            if match:
                current_plain = match.group(1).strip()
    flush()
    return sections, omitted


def check_page_text(
    page_label: str, text: str, reference: list[tuple[str, str]]
) -> list[str]:
    """Return a list of faults for one language page."""
    sections, omitted = parse_page(text)
    by_norm: dict[str, tuple[str, str | None]] = {}
    order: list[str] = []
    for norm, name, plain in sections:
        by_norm[norm] = (name, plain)
        order.append(norm)

    faults: list[str] = []
    ref_norms: list[str] = []
    for fn_name, expected_plain in reference:
        norm = normalize(fn_name)
        if norm in by_norm:
            ref_norms.append(norm)
            heading_name, actual_plain = by_norm[norm]
            if actual_plain is None:
                faults.append(
                    f"{page_label}: section {heading_name} has no '**In plain words:**' line"
                )
            elif actual_plain != expected_plain:
                faults.append(
                    f"{page_label}: section {heading_name} 'In plain words' differs:\n"
                    f"  got:  {actual_plain}\n"
                    f"  want: {expected_plain}"
                )
        elif norm not in omitted:
            faults.append(
                f"{page_label}: missing {fn_name} (no ### section and not on 'Not in this language')"
            )

    seen_ref_order = [norm for norm in order if norm in set(ref_norms)]
    if seen_ref_order != ref_norms:
        faults.append(
            f"{page_label}: function section order does not match docs/pages/functions.md"
        )
    return faults


def self_test() -> int:
    """Verify check_page_text catches missing functions, bad wording, and accepts valid forms."""
    ref = [
        ("write_roman", "Writes a Roman numeral."),
        ("best_fraction", "Finds the nearest fraction."),
    ]
    good = (
        "### `WriteRoman`\n\n"
        "**In plain words:** Writes a Roman numeral.\n\n"
        "### `rm_numconv_best_fraction`\n\n"
        "**In plain words:** Finds the nearest fraction.\n"
    )
    if check_page_text("good.md", good, ref):
        print("self-test failed: valid page reported faults")
        return 1

    omitted_ok = (
        "### `write_roman`\n\n"
        "**In plain words:** Writes a Roman numeral.\n\n"
        "Not in this language: `best_fraction`.\n"
    )
    if check_page_text("omitted.md", omitted_ok, ref):
        print("self-test failed: page with 'Not in this language' reported faults")
        return 1

    missing = "### `write_roman`\n\n**In plain words:** Writes a Roman numeral.\n"
    missing_faults = check_page_text("missing.md", missing, ref)
    if not any("missing best_fraction" in f for f in missing_faults):
        print("self-test failed: missing function was not detected")
        return 1

    bad_plain = (
        "### `write_roman`\n\n"
        "**In plain words:** Wrong text.\n\n"
        "Not in this language: `best_fraction`.\n"
    )
    bad_faults = check_page_text("bad.md", bad_plain, ref)
    if not any("In plain words" in f for f in bad_faults):
        print("self-test failed: mismatched 'In plain words' was not detected")
        return 1

    bad_order = (
        "### `bestFraction`\n\n"
        "**In plain words:** Finds the nearest fraction.\n\n"
        "### `writeRoman`\n\n"
        "**In plain words:** Writes a Roman numeral.\n"
    )
    order_faults = check_page_text("order.md", bad_order, ref)
    if not any("order" in f for f in order_faults):
        print("self-test failed: wrong section order was not detected")
        return 1

    print("check_pages: self-test ok")
    return 0


def main(argv: list[str]) -> int:
    """Run either the self-test or the check across all language pages."""
    if "--self-test" in argv:
        return self_test()
    reference = parse_reference(FUNCTIONS_DOC.read_text(encoding="utf-8"))
    faults: list[str] = []
    for rel in PAGES:
        path = ROOT / rel
        if not path.is_file():
            faults.append(f"{rel}: file does not exist")
            continue
        faults.extend(check_page_text(rel, path.read_text(encoding="utf-8"), reference))
    if faults:
        print("\n".join(faults))
        return 1
    print(f"check_pages: ok, {len(PAGES)} pages x {len(reference)} functions")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
