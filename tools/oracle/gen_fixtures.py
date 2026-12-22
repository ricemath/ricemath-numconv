"""Write tests/fixtures/values.tsv and its MANIFEST: python3 -I tools/oracle/gen_fixtures.py.

The generator builds each text from tables of decimal digits and three-digit groups. The seed
uses another method: greedy subtraction.
Columns: function, args, error, value, scale. Arguments are separated by a semicolon and list
items by a comma. No route calls the crate.
"""

import hashlib
import platform
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "tests" / "fixtures" / "values.tsv"
ROWS: list[str] = []


def text(value: object) -> str:
    """Give the text of an argument: a list becomes items with commas."""
    if isinstance(value, (list, tuple)):
        return ",".join(text(v) for v in value)
    if isinstance(value, float):
        return repr(value)
    return str(value)


def row(name: str, args: list[object], value: object, *, error: str = "", scale: str = "") -> None:
    """Add one fixture row."""
    joined = ";".join(text(a) for a in args)
    ROWS.append("\t".join([name, joined, error, text(value), scale]))


SMALL = [
    "zero",
    "one",
    "two",
    "three",
    "four",
    "five",
    "six",
    "seven",
    "eight",
    "nine",
    "ten",
    "eleven",
    "twelve",
    "thirteen",
    "fourteen",
    "fifteen",
    "sixteen",
    "seventeen",
    "eighteen",
    "nineteen",
]
TENS = ["twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
GROUPS_OF_3 = [
    "thousand",
    "million",
    "billion",
    "trillion",
    "quadrillion",
    "quintillion",
    "sextillion",
    "septillion",
    "octillion",
    "nonillion",
    "decillion",
    "undecillion",
]
ODD_ORDINALS = {
    "one": "first",
    "two": "second",
    "three": "third",
    "five": "fifth",
    "eight": "eighth",
    "nine": "ninth",
    "twelve": "twelfth",
}
SAMPLE = [*range(121), 199, 200, 999, 1000, 1001, 1010, 1100, 1999, 12345, 100000, 999999]
SAMPLE += [10**6, 10**6 + 1, 10**9 + 10**6, 2**63 - 1, 2**64, 10**36, 2**127 - 1]


def roman() -> None:
    """Join the four tables of the decimal digits."""
    ones = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]
    tens = ["", "X", "XX", "XXX", "XL", "L", "LX", "LXX", "LXXX", "XC"]
    hundreds = ["", "C", "CC", "CCC", "CD", "D", "DC", "DCC", "DCCC", "CM"]
    for n in range(1, 4000):
        value = "M" * (n // 1000) + hundreds[n // 100 % 10] + tens[n // 10 % 10] + ones[n % 10]
        row("roman", [n], value)
    for bad in ("IIII", "IC", "VX", "IXI", "MMMM", "iv", "", "X ", "VV", "CMC"):
        row("parse_roman", [bad], "", error="invalid")


def below_thousand(n: int) -> str:
    """Give the words of a number from 1 to 999."""
    words = []
    if n >= 100:
        words += [SMALL[n // 100], "hundred"]
        n %= 100
    if n >= 20:
        words.append(TENS[n // 10 - 2] + (f"-{SMALL[n % 10]}" if n % 10 else ""))
    elif n:
        words.append(SMALL[n])
    return " ".join(words)


def cardinal(n: int) -> str:
    """Give the words of a number: the decimal text in groups of three digits."""
    if n < 0:
        return "minus " + cardinal(-n)
    if n == 0:
        return "zero"
    groups = f"{n:,}".split(",")
    words = []
    for place, digits in enumerate(groups):
        if int(digits):
            words.append(below_thousand(int(digits)))
            left = len(groups) - 1 - place
            words += [GROUPS_OF_3[left - 1]] if left else []
    return " ".join(words)


def ordinal(n: int) -> str:
    """Change the last word of the cardinal number."""
    found = cardinal(n)
    cut = max(found.rfind(" "), found.rfind("-")) + 1
    last = found[cut:]
    if last in ODD_ORDINALS:
        return found[:cut] + ODD_ORDINALS[last]
    return found[:cut] + (last[:-1] + "ieth" if last.endswith("y") else last + "th")


def words() -> None:
    """Write the words of the sample, also for negative numbers."""
    for n in SAMPLE:
        row("cardinal", [n], cardinal(n))
        row("ordinal", [n], ordinal(n))
        suffix = "th" if n % 100 in (11, 12, 13) else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
        row("ordinal_number", [n], f"{n}{suffix}")
    row("cardinal", [-(2**127)], cardinal(-(2**127)))
    row("cardinal", [-42], cardinal(-42))
    for bad in ("", "one one", "hundred", "million", "twenty-ten", "one thousand million"):
        row("parse_cardinal", [bad], "", error="invalid")


def radix() -> None:
    """Take the digits by repeated division, for each kind of base."""
    signs = "0123456789abcdefghijklmnopqrstuvwxyz"
    for n in [0, 1, 2, 9, 10, 35, 36, 255, 1000, 65535, 2**64, 2**127 - 1]:
        for value in {n, -n}:
            for base in (2, 3, 8, 10, 16, 36):
                left, digits = n, ""
                while left or not digits:
                    digits = signs[left % base] + digits
                    left //= base
                row("radix", [value, base], ("-" if value < 0 else "") + digits)
            for base in (2, 10):
                left, digits = value, ""
                while left or not digits:
                    digit = left % base
                    digits = signs[digit] + digits
                    left = (left - digit) // -base
                row("negative_radix", [value, base], digits)
            left, digits = value, ""
            while left or not digits:
                digit = (left + 1) % 3 - 1
                digits = "-0+"[digit + 1] + digits
                left = (left - digit) // 3
            row("balanced_ternary", [value], digits)


GROUPS = (roman, words, radix)


def main() -> None:
    """Make every group of rows and write the two files."""
    for group in GROUPS:
        group()
    made_with = f"Python {platform.python_version()}"
    head = [
        f"# generator: tools/oracle/gen_fixtures.py ({made_with})",
        "function\targs\terror\tvalue\tscale",
    ]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(head + ROWS) + "\n", encoding="utf-8")
    lines = ["# sha256, data rows, file"]
    for path, count in ((OUT, len(ROWS)), (Path(__file__).resolve(), 0)):
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        lines.append(f"{digest} {count} {path.relative_to(ROOT)}")
    (OUT.parent / "MANIFEST").write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
