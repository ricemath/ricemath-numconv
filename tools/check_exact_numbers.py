# Exact numbers use integer fractions; cited marks measurements, exact-ok marks limits or tables.
"""Check Rust decimal tokens without rounding them to binary floats."""

from __future__ import annotations

import argparse
import re
from fractions import Fraction
from pathlib import Path
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from collections.abc import Iterator

ROOT = Path(__file__).resolve().parents[1]
TOKEN = re.compile(
    r'(?P<stop>^[ \t]*#\[cfg\(test\)\][ \t]*\r?$)'
    r'|(?P<block>/\*)'
    r'|(?P<comment>//[^\n]*)'
    r'|(?P<raw>(?:br|cr|r)\#*")'
    r'|(?P<string>(?:b|c)?"(?:\\.|[^"\\])*")'
    r"|(?P<char>b?'(?:\\(?:u\{[0-9a-fA-F_]+\}|x[0-9a-fA-F]{2}|.)|[^'\\\n])')"
    r'|(?P<number>0(?:x[0-9a-fA-F_]+|o[0-7_]+|b[01_]+)[a-zA-Z0-9_]*'
    r'|[0-9][0-9_]*(?:\.(?![.a-zA-Z_])[0-9_]*)?'
    r'(?:[eE][+-]?[0-9_]+)?(?:[a-zA-Z][a-zA-Z0-9_]*)?)'
    r'|(?P<word>[a-zA-Z_][a-zA-Z0-9_]*)'
    r'|(?P<space>[^\S\n]+|\n)'
    r'|(?P<punct>\.\.=|\.\.|.)',
    re.MULTILINE | re.DOTALL,
)
DECIMAL = re.compile(
    r"[0-9][0-9_]*(?:\.[0-9_]*)?(?:[eE][+-]?[0-9_]+)?(?:f32|f64)?"
)
MARK = re.compile(r"^(cited-begin|exact-ok-begin|cited|exact-ok):(.*)$")


def block_end(text: str, start: int) -> int:
    """Skip one block comment, including all nested block comments."""
    depth = 1
    position = start + 2
    while position < len(text) and depth:
        if text.startswith("/*", position):
            depth += 1
            position += 2
        elif text.startswith("*/", position):
            depth -= 1
            position += 2
        else:
            position += 1
    return position


def token_end(text: str, match: re.Match[str]) -> int:
    """Find the end of a regular token, nested comment or raw string."""
    if match.lastgroup == "block":
        return block_end(text, match.start())
    if match.lastgroup == "raw":
        closing = '"' + "#" * match.group().count("#")
        end = text.find(closing, match.end())
        return len(text) if end < 0 else end + len(closing)
    return match.end()


def tokens(text: str) -> Iterator[tuple[str, str, int]]:
    """Yield code and line comments up to a real test attribute line."""
    position = 0
    line = 1
    previous = ""
    while position < len(text):
        match = TOKEN.match(text, position)
        if match is None or match.lastgroup == "stop":
            break
        kind = match.lastgroup or "punct"
        end = token_end(text, match)
        if (
            kind == "number"
            and previous == "."
            and (index_match := re.match(r"[0-9_]+", text[position:]))
        ):
            end = position + len(index_match[0])
        fragment = text[position:end]
        if kind in {"number", "comment"}:
            yield kind, fragment, line
        if kind not in {"space", "comment", "block"}:
            previous = fragment
        line += fragment.count("\n")
        position = end


def marked_lines(items: list[tuple[str, str, int]], path: str) -> tuple[set[int], list[str]]:
    """Validate mark reasons and collect lines covered by each mark."""
    active: set[str] = set()
    allowed: set[int] = set()
    faults: list[str] = []
    for kind, fragment, line in items:
        if active:
            allowed.add(line)
        if kind != "comment":
            continue
        comment = fragment[2:].strip()
        if match := MARK.fullmatch(comment):
            name, reason = match.groups()
            if not reason.strip():
                faults.append(f"{path}:{line}: {name} mark needs text after the colon")
            elif name.endswith("-begin"):
                active.add(name.removesuffix("-begin"))
                allowed.add(line)
            else:
                allowed.add(line)
        elif comment in {"cited-end", "exact-ok-end"}:
            active.discard(comment.removesuffix("-end"))
    return allowed, faults


def is_inexact(literal: str) -> bool:
    """Test the reduced decimal denominator without binary rounding."""
    if not DECIMAL.fullmatch(literal):
        return False
    if not any(mark in literal for mark in (".", "e", "E", "f32", "f64")):
        return False
    value = re.sub(r"f(?:32|64)$", "", literal).replace("_", "")
    denominator = Fraction(value).denominator
    return bool(denominator & (denominator - 1))


PASS_CASES = (
    "1.0 / 3.0",
    "0.5 + 1.5 + 0.125 + 1e3 + 1e0 + 2.0e1",
    "0.1; // cited: Smith 1990",
    "// cited-begin: Smith 1990\n0.1\n0.2\n// cited-end",
    "1e-18; // exact-ok: stop limit",
    "// exact-ok-begin: formula 4/405\n0.3\n// exact-ok-end",
    "7 + 0xFF + 0b1 + 0o7 + 1_000",
    "pair.0 + pair.1.0; 1..2; 1.max(2); 3u8",
    '"0.1"; // 0.1\n/* 0.1 /* 0.1 */ 0.1 */ r#"0.3"#',
    '"0.1"',
    "// 0.1",
    "/* 0.1 /* 0.2 */ 0.3 */",
    'r##"0.1 " 0.2"##',
    "'0'; '.'; '\\x31'; '\\u{31}'; b'0'",
    "3f64 + 2_f32 + 1_000.5",
    "7i128 + 1_000usize + 0xFF_u64 + 0o7u8 + 0b1i32",
    "1..=2; 1..2.0; pair . 1 . 0; 1.foo(2)",
    "\n    #[cfg(test)]\n0.3",
    (
        "// cited-begin: source\n0.1\n// exact-ok-begin: formula\n0.2\n"
        "// cited-end\n0.3\n// exact-ok-end"
    ),

    "#[cfg(test)]\n0.3",
    "fn f<'a>(x: &'a f64) {}",
)
FAIL_CASES = (
    "0.3333333333333333",
    "0.1_f64",
    "0.1f32",
    "1e-7",
    "2.5e-3",
    "3.1_41",
    "1_000.1",
    "1.1e0",
    "0.1; // cited:",
    "0.1; // exact-ok:",
    "// cited-begin:",
    "// exact-ok-begin:",
    "// exact-ok:   ",
    "// cited-begin: source\n0.1\n// cited-end\n\n0.2",
    "// exact-ok-begin: formula\n0.1\n// exact-ok-end\n0.2",
    '"// cited-begin: source"; 0.1',
    'r#"// cited: source"#; 0.1',
    '"text\n#[cfg(test)]\ntext"; 0.1',
    "/*\n#[cfg(test)]\n*/ 0.1",
    "/* // cited-begin: source */ 0.1",
    "/* nested /* block */ comment */\n0.1",

    "// cited-begin: source\n0.1\n// cited-end\n0.1",
    "0.1; // note: cited: x",
)


def check_text(text: str, path: str) -> list[str]:
    """Return diagnostics for unmarked inexact decimal tokens."""
    items = list(tokens(text))
    allowed, faults = marked_lines(items, path)
    faults.extend(
        f"{path}:{line}: literal {literal} is not exact; use a fraction or mark"
        for kind, literal, line in items
        if kind == "number" and line not in allowed and is_inexact(literal)
    )
    return faults


def self_test() -> None:
    """Exercise each required passing and failing Rust form in memory."""
    for text in PASS_CASES:
        if faults := check_text(text, "case.rs"):
            message = f"passing case {text!r}: {faults}"
            raise AssertionError(message)
    for text in FAIL_CASES:
        if not check_text(text, "case.rs"):
            message = f"failing case accepted: {text!r}"
            raise AssertionError(message)
    expected = "case.rs:2: literal 0.3333333333333333 is not exact; use a fraction or mark"
    if check_text("fn f() {\n0.3333333333333333\n}", "case.rs") != [expected]:
        message = "literal diagnostic differs"
        raise AssertionError(message)
    print("check_exact_numbers self-test: ok")


def check_scope(root: Path) -> list[str]:
    """Check every scope entry and report missing files as errors."""
    faults: list[str] = []
    for entry in (root / "tools/exact_scope.txt").read_text(encoding="utf-8").splitlines():
        if not entry.strip():
            continue
        path = root / entry
        if not path.is_file():
            faults.append(f"{entry}: scope path is not a file")
        else:
            faults.extend(check_text(path.read_text(encoding="utf-8"), entry))
    return faults


def main() -> int:
    """Run either the in-memory self-test or the repository scope check."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    try:
        faults = check_scope(ROOT)
    except OSError as error:
        print(f"check_exact_numbers: {error}")
        return 1
    if faults:
        print("\n".join(faults))
        return 1
    print("check_exact_numbers: ok")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
