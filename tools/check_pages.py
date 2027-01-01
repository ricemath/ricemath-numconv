"""Check language pages against docs/pages/functions.md (standard library only).

It also checks the form of each user page (a page with the user-page mark).

Every function in docs/pages/functions.md must have a `###` section with the
same `**In plain words:**` text, or appear on a `Not in this language:` line.
Run:
  python3 -I tools/check_pages.py
  python3 -I tools/check_pages.py --self-test
  python3 -I tools/check_pages.py --page FILE   (form faults of one page)
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FUNCTIONS_DOC = ROOT / "docs/pages/functions.md"
PAGES = (
    "blood/README.md",
    "python/README.md",
    "wasm/js/README.md",
    "docs/c-api.md",
    "cobol/README.md",
    "go/README.md",
    "docs/ada.md",
    "docs/perl.md",
)
PREP_MARK = "<!-- package: in preparation -->"
PREP_PAGES = ("kotlin/README.md", "php/README.md", "swift/README.md", "vb/README.md")

_PLAIN_RE = re.compile(r"^\*\*In plain words:\*\*\s*(.+)$")
_NOT_IN_LANG_RE = re.compile(r"^(?:\*\*)?Not in this language:(?:\*\*)?\s*(.+)$", re.IGNORECASE)
_FN_HEADING_RE = re.compile(r"^###\s+`?([A-Za-z][A-Za-z0-9_]*)`?\s*$")

MARK = "<!-- user-page -->"
NEEDED = ("README.md", "docs/pages/functions.md", "docs/pages/under-construction.md")
FOLDERS = {
    "blood": ("blood/README.md",),
    "capi": ("docs/c-api.md",),
    "wasm": ("wasm/js/README.md",),
    "python": ("python/README.md",),
    "go": ("go/README.md",),
    "ada": ("ada/README.md", "docs/ada.md"),
    "r": ("r/README.md",),
    "java": ("java/README.md",),
    "csharp": ("csharp/README.md",),
    "fortran": ("fortran/README.md",),
    "cobol": ("cobol/README.md",),
    "perl": ("perl/README.md", "docs/perl.md"),
    "kotlin": ("kotlin/README.md",),
    "php": ("php/README.md",),
    "swift": ("swift/README.md",),
    "vb": ("vb/README.md",),
    "matlab": ("matlab/README.md", "docs/matlab.md"),
    "excel": ("excel/README.md", "docs/excel.md"),
    "excel-xll": ("excel-xll/README.md", "docs/excel-xll.md"),
}
PARTS = (
    "**Languages:**",
    "[Blood](https://github.com/ricemath/ricemath-numconv/blob/main/blood/README.md)",
    "justanyone.com",
    "LICENSE-MIT",
    "LICENSE-APACHE",
)
BANNED = re.compile(r"factory-progress|\bdev-0\d\d\b|PLAN\.md|/home/")


def faults(label: str, text: str) -> list[str]:
    """Return the form faults of one user page."""
    out = [f"{label}: missing: {part}" for part in (MARK, *PARTS) if part not in text]
    out += [f"{label}: not for a user page: {m}" for m in sorted(set(BANNED.findall(text)))]
    if not label.startswith("docs/pages/") and "\n## Release notes" not in text:
        out.append(f"{label}: missing: ## Release notes")
    return out


def form_faults() -> tuple[list[str], int]:
    """Check the needed pages and the page of each language folder."""
    pages = list(NEEDED)
    out: list[str] = []
    for folder, names in FOLDERS.items():
        if (ROOT / folder).is_dir():
            here = [name for name in names if (ROOT / name).is_file()]
            pages += here[:1]
            if not here:
                out.append(f"{names[0]}: missing: the page of {folder}/")
    for name in pages:
        path = ROOT / name
        if path.is_file():
            out += faults(name, path.read_text(encoding="utf-8"))
        else:
            out.append(f"{name}: missing")
    return out, len(pages)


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


def _non_code_lines(text: str) -> list[str]:
    """Return stripped lines outside fenced code blocks."""
    out: list[str] = []
    in_code = False
    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith("```"):
            in_code = not in_code
            continue
        if not in_code:
            out.append(line)
    return out


def parse_page(text: str) -> tuple[list[tuple[str, str, str | None]], set[str]]:
    """Return (sections, omitted) from a language documentation page.

    sections is a list of (norm_name, heading_name, plain_words_or_None).
    omitted is the set of normalized names on 'Not in this language:' lines.
    """
    sections: list[tuple[str, str, str | None]] = []
    omitted: set[str] = set()
    current: tuple[str, str] | None = None
    current_plain: str | None = None

    def flush() -> None:
        if current is not None:
            sections.append((current[0], current[1], current_plain))

    for line in _non_code_lines(text):
        not_match = _NOT_IN_LANG_RE.match(line)
        if not_match:
            items = not_match.group(1).rstrip(".")
            omitted.update(normalize(tok) for tok in re.findall(r"[A-Za-z][A-Za-z0-9_]*", items))
            continue
        if line.startswith("## "):
            flush()
            current = None
            current_plain = None
            continue
        if line.startswith("### "):
            flush()
            heading = _FN_HEADING_RE.match(line)
            current = (normalize(heading.group(1)), heading.group(1)) if heading else None
            current_plain = None
            continue
        if current is not None and current_plain is None:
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
                f"{page_label}: missing {fn_name} "
                "(no ### section and not on 'Not in this language')"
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
    # A language page without the in-preparation line and without functions is a fault.
    bare = "# numconv for Kotlin\n\nNo functions here.\n"
    bare_ok = PREP_MARK not in bare and bool(check_page_text("kotlin/README.md", bare, ref))
    if check_page_text("good.md", good, ref) or not bare_ok:
        print("self-test failed: valid page reported faults or a bare page passed")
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
    if "--page" in argv:
        label = argv[argv.index("--page") + 1]
        found = faults(label, Path(label).read_text(encoding="utf-8"))
        print("\n".join(found))
        return 1 if found else 0
    reference = parse_reference(FUNCTIONS_DOC.read_text(encoding="utf-8"))
    problems: list[str] = []
    for rel in PAGES + PREP_PAGES:
        path = ROOT / rel
        if not path.is_file():
            problems.append(f"{rel}: file does not exist")
            continue
        text = path.read_text(encoding="utf-8")
        if rel in PREP_PAGES and PREP_MARK in text:
            continue
        problems.extend(check_page_text(rel, text, reference))
    form, count = form_faults()
    problems.extend(form)
    if problems:
        print("\n".join(problems))
        return 1
    print(f"user pages: ok, {count} pages")
    print(f"check_pages: ok, {len(PAGES) + len(PREP_PAGES)} pages x {len(reference)} functions")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
