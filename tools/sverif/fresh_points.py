"""Write tests/sverif/generated/fresh_points.tsv: oracle points that are not in tests/fixtures/.

Run: python3 -I tools/sverif/fresh_points.py [--upstream-src PATH]

The oracle is the pair of modules tools/oracle/gen_fixtures.py and tools/oracle/gen_fraction.py
(imported, not changed) plus exact `fractions` and `decimal` arithmetic. `nearest_fraction_error`
is computed with mpmath at 60 digits. The script does not call the crate.
The upstream route: PROVENANCE.md says `read: none`, so without `--upstream-src` the column is `-`.
Columns: function, args (semicolon between arguments), oracle value, upstream value or `-`.
"""

import argparse
import importlib.util
import math
import random
import struct
import sys
from datetime import UTC, datetime
from decimal import Context, Decimal
from fractions import Fraction
from pathlib import Path
from types import ModuleType

import mpmath

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "tests" / "sverif" / "generated" / "fresh_points.tsv"


def load(name: str) -> ModuleType:
    """Import an oracle module by path (the module only defines names when imported)."""
    path = ROOT / "tools" / "oracle" / f"{name}.py"
    spec = importlib.util.spec_from_file_location(name, path)
    if spec is None or spec.loader is None:
        raise ImportError(name)
    module = importlib.util.module_from_spec(spec)
    sys.modules[name] = module
    spec.loader.exec_module(module)
    return module


GF = load("gen_fixtures")
GR = load("gen_fraction")
SEED = 20261226
SIGNS = "0123456789abcdefghijklmnopqrstuvwxyz"


def f32(x: float) -> float:
    """Round a double to the nearest f32."""
    try:
        return struct.unpack("f", struct.pack("f", x))[0]
    except OverflowError:
        return math.inf


def text(a: object) -> str:
    """Write one argument."""
    return repr(a) if isinstance(a, float) else str(a)


def fixture_keys() -> set[tuple[str, ...]]:
    """Every (function, args) of the fixtures; float arguments also as their f32 rounding."""
    keys: set[tuple[str, ...]] = set()
    for name in ("values.tsv", "fraction.tsv"):
        for line in (ROOT / "tests" / "fixtures" / name).read_text().splitlines()[2:]:
            c = line.split("\t")
            keys.add((c[0], c[1]))
            parts = c[1].split(";")
            if c[0] in FLOAT_FIRST:
                try:
                    parts[0] = repr(f32(float(parts[0])))
                except ValueError:
                    continue
                keys.add((c[0], ";".join(parts)))
    return keys


FLOAT_FIRST = {
    "float_to_fraction_exact",
    "best_fraction",
    "nearest_fraction_of",
    "nearest_fraction_error",
    "write_feet_inches",
}
ROWS: list[tuple[str, list[object], str]] = []


def add(name: str, args: list[object], value: object) -> None:
    """Keep one row."""
    ROWS.append((name, args, str(value)))


def digits_of(value: int, base: int) -> str:
    """Digits by repeated division (negative bases: the digit is the non-negative remainder)."""
    out, left = "", value
    while left or not out:
        d = left % abs(base)
        out = SIGNS[d] + out
        left = (left - d) // base
    return out


def balanced(value: int) -> str:
    """Balanced ternary digits."""
    out, left = "", value
    while left or not out:
        d = (left + 1) % 3 - 1
        out = "-0+"[d + 1] + out
        left = (left - d) // 3
    return out


def make_words(rng: random.Random) -> None:
    """Draw the points of roman, cardinal and ordinal."""
    for n in (3998, 3997, 1994, 3888, 444, rng.randint(1, 3999)):
        add("roman", [n], roman_text(n))
    cut = [10**k + rng.randint(1, 999) for k in (3, 6, 9, 12, 18, 30)]
    near = [10**k - 1 for k in (5, 8, 14, 21, 36, 38)]
    for n in (*cut, *near, -(10**37) - 7, 2**127 - 2, -(2**127) + 1):
        add("cardinal", [n], GF.cardinal(n))
    for n in (*cut[:4], 100, 2**128 - 1, 2**127 + 12, 10**20 + 13, 1011, 123, 1112, 98765):
        add("ordinal", [n], GF.ordinal(n))
        suffix = "th" if n % 100 in (11, 12, 13) else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
        add("ordinal_number", [n], f"{n}{suffix}")


def make_radix(rng: random.Random) -> None:
    """Draw the points of the digit functions."""
    for base in (2, 5, 7, 11, 13, 17, 23, 29, 31, 35, 36):
        v = rng.randint(-(2**100), 2**100)
        add("radix", [v, base], ("-" if v < 0 else "") + digits_of(abs(v), base))
        add("negative_radix", [v, base], digits_of(v, -base))
    for v in (2**127 - 1, -(2**127), 3**40 + 1, -(3**30), rng.randint(-(10**30), 10**30)):
        add("balanced_ternary", [v], balanced(v))
        add("radix", [v, 7], ("-" if v < 0 else "") + digits_of(abs(v), 7))


def make_exact() -> None:
    """Draw the points of the exact fraction functions."""
    for text_ in ("3.14159e2", "-12.5E-3", "007.50", "6.02e5", "-0.000125", "+9e0"):
        add("decimal_text_to_fraction", [text_], GR.frac(Fraction(text_.replace("+", ""))))
    doubles = [1e-7 * 3.3, 123456.789, -0.007, 2.0**-30 * 5, 1.1, 1e15 + 0.5, 1 / 3]
    for x in doubles[:6]:
        add("float_to_fraction_exact", [x], GR.frac(Fraction(x)))
    for x, lim in zip(doubles, (3, 50, 99, 1000, 8, 10**5, 12), strict=False):
        value = GR.best_value(x, lim)
        add("best_fraction", [x, lim], value)
        exact = Fraction(x)
        add("best_fraction_exact", [exact.numerator, exact.denominator, lim], value)
    # These dyadic values have exact decimal forms within the parser's integer limits.
    for n, d in ((1031, 1024), (-2053, 512), (65537, 256), (329, 8), (-29, 8)):
        x = n / d
        for lim in (1, 2, 7, 31, d):
            value = GR.best_value(x, lim)
            add("best_fraction", [x, lim], value)
            add("best_fraction_exact", [n, d, lim], value)
            # Use the exact decimal value of the binary double, not its short repr.
            add("best_fraction_text", [format(Decimal(x), "f"), lim], value)
    for x, d in (
        (0.0625 * 3, 16),
        (2.71, 64),
        (-5.43, 8),
        (11.999, 32),
        (143.5, 4),
        (0.9999, 16),
        # Cancellation, both residual signs, and large non-dyadic denominators.
        (0.3334, 10**12),
        (-0.3334, 10**12),
        (2.7, 10**6),
        (-2.7, 10**6),
        (math.nextafter(1.0, 0.0), 2**64 - 1),
        (math.nextafter(1.0, math.inf), 2**64 - 1),
        (2.0**60, 2**64 - 1),
        (2.0**-128, 3),
        (math.ulp(0.0), 2**64 - 1),
        (-math.ulp(0.0), 2**64 - 1),
    ):
        whole, num, den, err = GR.nearest(x, d)
        add("nearest_fraction_of", [x, d], f"{whole},{num},{den}")
        with mpmath.workdps(60):
            mp = mpmath.mpf(err.numerator) / mpmath.mpf(err.denominator)
            add("nearest_fraction_error", [x, d], mpmath.nstr(mp, 17))


def make_text() -> None:
    """Draw the points of the text functions."""
    for x, d in ((5.43, 16), (23.97, 8), (11.97, 16), (-0.3, 32), (1000.25, 4), (12.0, 8)):
        whole, num, den, _ = GR.nearest(abs(x), d)
        feet, inches = divmod(whole, 12)
        t = ("-" if x < 0 and (whole or num) else "") + (f"{feet}' " if feet else "")
        t += str(inches) + (f" {num}/{den}" if num else "") + '"'
        add("write_feet_inches", [x, d], t)
    for n, d in ((1001, 7), (-999, 12), (50, 5), (13, 4), (-1, 3), (123456789, 1000)):
        f = Fraction(n, d)
        whole, rest = divmod(abs(f.numerator), f.denominator)
        parts = ([str(whole)] if whole or not rest else []) + (
            [f"{rest}/{f.denominator}"] if rest else []
        )
        add("write_mixed", [n, d], ("-" if f < 0 else "") + " ".join(parts))
        add("write_fraction", [n, d], GR.frac(f))
        add("parse_fraction", [GR.frac(f)], GR.frac(f))


def make_decimal() -> None:
    """Draw the points of the decimal text functions."""
    for n, d, k in ((22, 7, 9), (-5, 16, 3), (1, 7, 6), (999, 1000, 2), (5, 6, 0), (1, 3, 100)):
        for mode, rounding in GR.MODES.items():
            ctx = Context(prec=400)
            q = ctx.divide(Decimal(n), Decimal(d))
            t = format(q.quantize(Decimal(1).scaleb(-k), rounding, ctx), "f")
            if Decimal(t) == 0:
                t = t.lstrip("-")
            exact = (Fraction(n, d) * 10**k).denominator == 1
            add(
                "fraction_to_decimal_text",
                [n, d, k, mode],
                f"{t}|{'exact' if exact else 'inexact'}",
            )
    for d in (4, 9, 12, 20, 625, 1024, 7**3):
        m = d
        for p in (2, 5):
            while m % p == 0:
                m //= p
        add("is_terminating_decimal", [d], "true" if m == 1 else "false")
        if m == 1:
            twos = (d & -d).bit_length() - 1
            r = d >> twos
            fives = 0
            while r % 5 == 0:
                r //= 5
                fives += 1
            add("decimal_digits_needed", [d], max(twos, fives))


class Wide(GR.Rng):
    """The oracle generator with enough draws for 127-bit ranges."""

    def randint(self, low: int, high: int) -> int:
        """Give an integer from low through high."""
        value = 0
        for _ in range(6):
            value = (value << 31) | self.bits()
        return low + value % (high - low + 1)


def bulk_integers(rng: Wide) -> None:
    """Top up the integer functions."""
    for _ in range(60):
        n = rng.randint(1, 3999)
        add("roman_text", [roman_text(n)], n)
    for _ in range(60):
        n = rng.randint(-(2 ** rng.randint(1, 126)), 2 ** rng.randint(1, 126))
        add("cardinal", [n], GF.cardinal(n))
        u = rng.randint(0, 2 ** rng.randint(1, 127))
        add("ordinal", [u], GF.ordinal(u))
        suffix = "th" if u % 100 in (11, 12, 13) else {1: "st", 2: "nd", 3: "rd"}.get(u % 10, "th")
        add("ordinal_number", [u], f"{u}{suffix}")
        v = rng.randint(-(2 ** rng.randint(1, 126)), 2 ** rng.randint(1, 126))
        base = rng.randint(2, 36)
        add("radix", [v, base], ("-" if v < 0 else "") + digits_of(abs(v), base))
        add("negative_radix", [v, base], digits_of(v, -base))
        add("balanced_ternary", [v], balanced(v))


def bulk_floats(rng: Wide) -> None:
    """Top up the float functions."""
    for _ in range(60):
        text_ = f"{rng.randint(-(10**8), 10**8)}.{rng.randint(0, 10**8):08d}e{rng.randint(-9, 9)}"
        add("decimal_text_to_fraction", [text_], GR.frac(Fraction(text_)))
    for _ in range(60):
        x = rng.uniform(-1000.0, 1000.0) * 10 ** rng.uniform(-6, 3)
        lim = rng.choice([2, 3, 8, 16, 64, 100, 999, 10**4, 10**6])
        add("float_to_fraction_exact", [x], GR.frac(Fraction(x)))
        add("best_fraction", [x, lim], GR.best_value(x, lim))
        d = rng.choice([2, 4, 8, 16, 32, 64])
        whole, num, den, err = GR.nearest(x, d)
        add("nearest_fraction_of", [x, d], f"{whole},{num},{den}")
        mp = mpmath.mpf(err.numerator) / mpmath.mpf(err.denominator)
        add("nearest_fraction_error", [x, d], mpmath.nstr(mp, 17))
        whole, num, den, _ = GR.nearest(abs(x), d)
        feet, inches = divmod(whole, 12)
        t = ("-" if x < 0 and (whole or num) else "") + (f"{feet}' " if feet else "")
        t += str(inches) + (f" {num}/{den}" if num else "") + '"'
        add("write_feet_inches", [x, d], t)


def bulk_fractions(rng: Wide) -> None:
    """Top up the fraction functions."""
    for _ in range(60):
        j = rng.randint(0, 10)
        f0 = Fraction(rng.randint(-(2**20), 2**20), 2**j)
        n, d = f0.numerator, f0.denominator
        x = n / d
        lim = rng.choice([1, 2, 7, 31, 100, d])
        value = GR.best_value(x, lim)
        add("best_fraction_exact", [n, d, lim], value)
        add("best_fraction_text", [format(Decimal(x), "f"), lim], value)
    for _ in range(60):
        n, d = rng.randint(-(10**9), 10**9), rng.randint(1, 5000)
        f = Fraction(n, d)
        whole, rest = divmod(abs(f.numerator), f.denominator)
        parts = ([str(whole)] if whole or not rest else []) + (
            [f"{rest}/{f.denominator}"] if rest else []
        )
        add("write_mixed", [n, d], ("-" if f < 0 else "") + " ".join(parts))
        add("write_fraction", [n, d], GR.frac(f))
        add("parse_fraction", [GR.frac(f)], GR.frac(f))
        k = rng.randint(0, 20)
        mode = rng.choice(list(GR.MODES))
        ctx = Context(prec=400)
        q = ctx.divide(Decimal(n), Decimal(d))
        t = format(q.quantize(Decimal(1).scaleb(-k), GR.MODES[mode], ctx), "f")
        if Decimal(t) == 0:
            t = t.lstrip("-")
        exact = (f * 10**k).denominator == 1
        add("fraction_to_decimal_text", [n, d, k, mode], f"{t}|{'exact' if exact else 'inexact'}")


def bulk_digits(rng: Wide) -> None:
    """Top up the terminating decimal functions."""
    for _ in range(80):
        d = rng.randint(2, 100000)
        m = d
        for p in (2, 5):
            while m % p == 0:
                m //= p
        add("is_terminating_decimal", [d], "true" if m == 1 else "false")
    for a in range(30):
        for b in range(12):
            d = 2**a * 5**b
            if d > 1 and d < 10**12 and rng.randint(0, 3) == 0:
                add("decimal_digits_needed", [d], max(a, b))


def roman_text(n: int) -> str:
    """Greedy subtraction (the method of the seed, independent of the crate)."""
    out = ""
    for v, s in (
        (1000, "M"),
        (900, "CM"),
        (500, "D"),
        (400, "CD"),
        (100, "C"),
        (90, "XC"),
        (50, "L"),
        (40, "XL"),
        (10, "X"),
        (9, "IX"),
        (5, "V"),
        (4, "IV"),
        (1, "I"),
    ):
        while n >= v:
            out += s
            n -= v
    return out


def main() -> None:
    """Write the file."""
    ap = argparse.ArgumentParser()
    ap.add_argument("--upstream-src", default=None)
    opts = ap.parse_args()
    rng = GR.Rng(SEED)
    make_words(rng)
    make_radix(rng)
    make_exact()
    make_text()
    make_decimal()
    rng = Wide(SEED)
    for bulk in (bulk_integers, bulk_floats, bulk_fractions, bulk_digits):
        bulk(rng)
    taken = fixture_keys()
    lines = []
    for name, args, value in ROWS:
        joined = ";".join(text(a) for a in args)
        if (name, joined) in taken:
            continue
        if (
            name in FLOAT_FIRST
            and (name, ";".join([repr(f32(float(str(args[0])))), *map(text, args[1:])])) in taken
        ):
            continue
        lines.append(f"{name}\t{joined}\t{value}\t-")
    upstream = "none" if opts.upstream_src is None else "given"
    head = (
        f"# generator: tools/sverif/fresh_points.py {datetime.now(tz=UTC).date().isoformat()} "
        f"mpmath {mpmath.__version__} upstream {upstream}\n"
    )
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(head + "function\targs\toracle\tupstream\n" + "\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
