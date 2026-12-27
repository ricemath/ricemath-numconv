"""Write tests/fixtures/fraction.tsv and its MANIFEST lines.

Run: python3 -I tools/oracle/gen_fraction.py.

The reference is Python `fractions.Fraction` (from a float, from a text, `limit_denominator`) and
`decimal.Decimal.quantize` (rounding modes). It shares no code with the crate and does not call it.
Columns: function, args, error, value, scale. Arguments are separated by a semicolon.
For best_fraction the value lists every fraction at the least distance (a tie has two) with a bar.
"""

import hashlib
import math
from collections.abc import Sequence
from decimal import (
    ROUND_DOWN,
    ROUND_HALF_EVEN,
    ROUND_HALF_UP,
    Context,
    Decimal,
)
from fractions import Fraction
from pathlib import Path
from typing import TypeVar

T = TypeVar("T")
ROOT = Path(__file__).resolve().parents[2]
FIX = ROOT / "tests" / "fixtures"
ROWS: list[str] = []
SEED = 20261224
VULGAR = {
    "¼": (1, 4), "½": (1, 2), "¾": (3, 4), "⅐": (1, 7), "⅑": (1, 9),
    "⅒": (1, 10), "⅓": (1, 3), "⅔": (2, 3), "⅕": (1, 5), "⅖": (2, 5),
    "⅗": (3, 5), "⅘": (4, 5), "⅙": (1, 6), "⅚": (5, 6), "⅛": (1, 8),
    "⅜": (3, 8), "⅝": (5, 8), "⅞": (7, 8),
}  # fmt: skip
MODES = {"half-even": ROUND_HALF_EVEN, "half-up": ROUND_HALF_UP, "toward-zero": ROUND_DOWN}


class Rng:
    """A small reproducible generator (a 64-bit linear congruential generator)."""

    def __init__(self, seed: int) -> None:
        """Start from a seed."""
        self.state = seed

    def bits(self) -> int:
        """Give 31 pseudo-random bits."""
        self.state = (self.state * 6364136223846793005 + 1442695040888963407) % 2**64
        return self.state >> 33

    def uniform(self, low: float, high: float) -> float:
        """Give a double from low up to high."""
        return low + (high - low) * (self.bits() / 2**31)

    def randint(self, low: int, high: int) -> int:
        """Give an integer from low through high (several draws for wide ranges)."""
        span = high - low + 1
        value = 0
        for _ in range(3):
            value = (value << 31) | self.bits()
        return low + value % span

    def choice(self, items: Sequence[T]) -> T:
        """Give one item."""
        return items[self.randint(0, len(items) - 1)]


def row(name: str, args: list[object], value: object, *, error: str = "", scale: str = "") -> None:
    """Add one fixture row."""
    joined = ";".join(repr(a) if isinstance(a, float) else str(a) for a in args)
    ROWS.append("\t".join([name, joined, error, str(value), scale]))


def frac(f: Fraction) -> str:
    """Write a fraction as num/den."""
    return f"{f.numerator}/{f.denominator}"


def doubles(rng: Rng) -> list[float]:
    """Random doubles over 1e-9 to 1e9, powers of two and the values of the task."""
    out = [math.pi, math.e, 0.1, 0.3333, 2.3, 0.5, 63.44, 1.0, 0.0, -0.75, -2.3]
    out += [2.0**k for k in range(-40, 41, 4)]
    out += [10 ** rng.uniform(-9, 9) * rng.choice([1, -1]) for _ in range(80)]
    return out


def best_value(x: float, limit: int) -> str:
    """Every fraction with a denominator up to limit that is nearest to x."""
    exact = Fraction(x)
    best = exact.limit_denominator(limit)
    twin = 2 * exact - best
    found = {best}
    if twin != best and twin.denominator <= limit:
        found.add(twin)
    return "|".join(sorted(map(frac, found)))


def make_best(rng: Rng) -> None:
    """Rows for the three best_fraction functions."""
    cases = [(math.pi, 10), (math.pi, 1000), (math.e, 100), (0.1, 100), (0.3333, 10)]
    for x in doubles(rng):
        cases += [(x, rng.choice([1, 2, 7, 16, 100, 1000, 10**6, 10**12]))]
    # Values exactly between two candidates: (2m+1)/2^j with a limit of 2^(j-1), and halves.
    for _ in range(25):
        j = rng.randint(2, 30)
        cases.extend(
            (((2 * rng.randint(0, 5000) + 1) / 2.0**j, 2 ** (j - 1)), (rng.randint(0, 99) + 0.5, 1))
        )
    for x, limit in cases:
        row("best_fraction", [x, limit], best_value(x, limit))
    for text, limit in (("0.333", 10), ("0.3333", 10), ("-0.142857", 100), ("3.14159", 1000)):
        row("best_fraction_text", [text, limit], frac(Fraction(text).limit_denominator(limit)))


def make_exact(rng: Rng) -> None:
    """Rows for decimal_text_to_fraction and float_to_fraction_exact."""
    texts = ["0.125", "1.50", "-0.75", "1e-3", "2.5E2", "0", "-0.0", "10", ".5", "5.", "+7.25e1"]
    texts += [f"{rng.randint(0, 10**9)}.{rng.randint(0, 10**9):09d}" for _ in range(40)]
    texts += [f"{rng.randint(-999, 999)}e{rng.randint(-20, 20)}" for _ in range(20)]
    for text in texts:
        row("decimal_text_to_fraction", [text], frac(Fraction(text.replace("+", ""))))
    for x in doubles(rng):
        row("float_to_fraction_exact", [x], frac(Fraction(x)))


def nearest(x: float, d: int) -> tuple[int, int, int, Fraction]:
    """Give the mixed number (whole, num, den) nearest to x, and the error."""
    exact = Fraction(x)
    k = round(abs(exact) * d)  # round half to even
    sign = -1 if exact < 0 else 1
    whole, rest = divmod(k, d)
    part = Fraction(rest, d)
    return sign * whole, sign * part.numerator, part.denominator, exact - sign * Fraction(k, d)


def make_nearest(rng: Rng) -> None:
    """Rows for nearest_fraction_of, nearest_fraction_error and write_feet_inches."""
    cases = [(2.3, 16), (63.44, 16), (0.5, 1), (1.5, 1), (2.5, 1), (0.03125, 16), (-2.3, 16)]
    cases += [(x, rng.choice([1, 2, 8, 16, 32, 64, 10**6, 10**12])) for x in doubles(rng)]
    for x, d in cases:
        whole, num, den, err = nearest(x, d)
        row("nearest_fraction_of", [x, d], f"{whole},{num},{den}")
        row("nearest_fraction_error", [x, d], repr(float(err)))
    for x, d in ((63.44, 16), (143.99, 16), (11.999, 16), (0.2, 16), (-63.44, 16), (0.0, 16)):
        cases.append((x, d))
    for x, d in cases:
        whole, num, den, _ = nearest(abs(x), d)
        feet, inches = divmod(whole, 12)
        text = ("-" if x < 0 and (whole or num) else "") + (f"{feet}' " if feet else "")
        text += str(inches) + (f" {num}/{den}" if num else "") + '"'
        row("write_feet_inches", [x, d], text)


def make_nearest_error_wide() -> None:
    """Rows for nearest_fraction_error over small, large, negative, subnormal and exact cases.

    The rows use their own generator, so the rows of the other functions do not change.
    """
    rng = Rng(SEED + 1)
    denominators = [1, 16, 1000, 10**12, 2**63, 2**64 - 1]
    xs: list[float] = [0.3333, 0.5, 0.25, 3.0, -1.5, 0.0625, 0.0, -0.0, 5e-324, 1e-310]
    xs += [2.2250738585072014e-308, 1.5e308, 2.0**-60, 2.0**52 + 0.5, 1.0 - 2.0**-53]
    xs += [10 ** rng.uniform(-30, 30) * rng.choice([1, -1]) for _ in range(30)]
    xs += [rng.uniform(-1, 1) * 2.0 ** rng.randint(-1074, 60) for _ in range(20)]
    for d in denominators:
        for x in xs:
            if abs(Fraction(x)) * d >= 2**100:
                continue  # the whole part does not fit the result, as in nearest_fraction_of
            err = nearest(x, d)[3]
            row("nearest_fraction_error", [repr(x), d], repr(float(err)))


def make_decimal(rng: Rng) -> None:
    """Rows for fraction_to_decimal_text."""
    cases = [(1, 8, 3), (1, 3, 4), (2, 3, 2), (1, 8, 2), (-1, 8, 2), (-1, 1000, 2), (7, 2, 0)]
    cases += [
        (rng.randint(-(10**6), 10**6), rng.randint(1, 10**12), rng.randint(0, 30))
        for _ in range(60)
    ]
    cases += [(rng.randint(1, 99), 8, rng.randint(0, 5)) for _ in range(20)]
    for num, den, digits in cases:
        for mode, rounding in MODES.items():
            ctx = Context(prec=400)
            quotient = ctx.divide(Decimal(num), Decimal(den))
            text = format(quotient.quantize(Decimal(1).scaleb(-digits), rounding, ctx), "f")
            if Decimal(text) == 0:
                text = text.lstrip("-")
            exact = (Fraction(num, den) * 10**digits).denominator == 1
            row(
                "fraction_to_decimal_text",
                [num, den, digits, mode],
                text,
                scale="exact" if exact else "inexact",
            )


def make_text(rng: Rng) -> None:
    """Rows for write_mixed, parse_fraction and the number theory helpers."""
    for _ in range(60):
        num, den = rng.randint(-(10**4), 10**4), rng.randint(1, 100)
        f = Fraction(num, den)
        whole, rest = divmod(abs(f.numerator), f.denominator)
        parts = ([str(whole)] if whole or not rest else []) + (
            [f"{rest}/{f.denominator}"] if rest else []
        )
        row("write_mixed", [num, den], ("-" if f < 0 else "") + " ".join(parts))
    for text in ("37/16", "2 5/16", "-1 1/2", "3", "-0", "6/4", "0/5", "+3/4", "2 8/4"):
        sign = -1 if text.startswith("-") else 1
        body = text.lstrip("+-")
        whole, _, rest = body.partition(" ") if " " in body else ("0", "", body)
        n, _, d = rest.partition("/")
        f = sign * (int(whole) + Fraction(int(n), int(d or 1)))
        row("parse_fraction", [text], frac(Fraction(f)))
    for char, (n, d) in VULGAR.items():
        row("parse_fraction", [char], f"{n}/{d}")
        row("parse_fraction", [f"2{char}"], frac(2 + Fraction(n, d)))
        row("parse_fraction", [f"-1 {char}"], frac(-(1 + Fraction(n, d))))
    for text in ("", "1/0", "abc", "1/", "/2", "1 2", "1.5", "- 1/2", "1/2/3", "1 1/0", "½½"):
        row("parse_fraction", [text], "", error="invalid")
    for den in (1, 2, 5, 8, 10, 16, 125, 3, 6, 7, 12, 40, 1000, 3**5, 2**20 * 5**3):
        n = den
        while n % 2 == 0:
            n //= 2
        while n % 5 == 0:
            n //= 5
        row("is_terminating_decimal", [den], "true" if n == 1 else "false")
        if n == 1:
            twos = (den & -den).bit_length() - 1
            fives = round(math.log(den // 2**twos, 5)) if den // 2**twos > 1 else 0
            row("decimal_digits_needed", [den], max(twos, fives))


def main() -> None:
    """Write the fixture file and its MANIFEST lines."""
    rng = Rng(SEED)
    for make in (make_exact, make_best, make_nearest, make_decimal, make_text):
        make(rng)
    make_nearest_error_wide()
    head = "# Written by tools/oracle/gen_fraction.py (fractions, decimal). Do not edit.\n"
    head += "function\targs\terror\tvalue\tscale\n"
    data = (head + "\n".join(ROWS) + "\n").encode()
    (FIX / "fraction.tsv").write_bytes(data)
    mine = Path(__file__).read_bytes()
    manifest = FIX / "MANIFEST"
    keep = [
        line
        for line in manifest.read_text().splitlines()
        if not line.endswith(("fraction.tsv", "gen_fraction.py"))
    ]
    keep.extend(
        (
            f"{hashlib.sha256(data).hexdigest()} {len(ROWS)} tests/fixtures/fraction.tsv",
            f"{hashlib.sha256(mine).hexdigest()} 0 tools/oracle/gen_fraction.py",
        )
    )
    manifest.write_text("\n".join(keep) + "\n")


if __name__ == "__main__":
    main()
