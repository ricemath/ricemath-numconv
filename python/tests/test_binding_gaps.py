"""Cover the Write error mapping and write_fraction / best_fraction_exact on fresh oracle rows."""

from __future__ import annotations

import ctypes
import math
import struct
import unittest
from fractions import Fraction
from pathlib import Path
from typing import TYPE_CHECKING

import pyrmathnumconv as nc

if TYPE_CHECKING:
    from collections.abc import Callable

__all__ = ["FreshFractionRows", "WriteErrorMapping"]

ROOT = Path(__file__).resolve().parents[2]
FRESH = [
    line.split("\t")
    for line in (ROOT / "tests/sverif/generated/fresh_points.tsv")
    .read_text()
    .splitlines()
    if line and not line.startswith("#")
][1:]


def rejected(call: Callable[[], object]) -> nc.NumconvError:
    """Return the structured error, or fail if the call succeeds."""
    try:
        call()
    except nc.NumconvError as error:
        return error
    message = "expected NumconvError"
    raise AssertionError(message)


class WriteErrorMapping(unittest.TestCase):
    """The Write error is status 5 (INTERNAL) of the C library."""

    def test_internal_status_is_numconv_error(self) -> None:
        """Status 5 raises NumconvError of kind internal, not the overflow subclass."""
        name = ctypes.create_string_buffer(b"internal")
        reason = ctypes.create_string_buffer(b"conversion failed")
        detail = vars(nc)["_Detail"](
            5,
            ctypes.addressof(name),
            8,
            ctypes.addressof(reason),
            17,
            0,
            0,
        )
        error = rejected(lambda: vars(nc)["_check"](5, detail))
        assert not isinstance(error, nc.NumconvOverflowError)
        assert error.kind == "internal"
        assert "internal" in str(error)


class FreshFractionRows(unittest.TestCase):
    """Fresh oracle rows for write_fraction and best_fraction_exact."""

    def test_write_fraction(self) -> None:
        """write_fraction equals the oracle text."""
        rows = [r for r in FRESH if r[0] == "write_fraction"]
        assert rows
        for _, args, oracle, *_ in rows:
            num, den = args.split(";")
            assert nc.write_fraction(int(num), int(den)) == oracle

    def test_best_fraction_exact(self) -> None:
        """best_fraction_exact of the exact double equals the best_fraction oracle."""
        rows = [r for r in FRESH if r[0] == "best_fraction"]
        assert rows
        for _, args, oracle, *_ in rows:
            x, limit = args.split(";")
            exact = Fraction(float(x))
            got = nc.best_fraction_exact(exact.numerator, exact.denominator, int(limit))
            assert f"{got.numerator}/{got.denominator}" == oracle

    def test_all_fresh_functions(self) -> None:
        """All 26 public functions match at least 50 independent oracle arguments."""
        calls = {
            "roman_text": lambda a: str(nc.parse_roman(a[0])),
            "cardinal": lambda a: nc.write_cardinal(int(a[0])),
            "ordinal": lambda a: nc.write_ordinal(int(a[0])),
            "ordinal_number": lambda a: nc.write_ordinal_number(int(a[0])),
            "radix": lambda a: nc.write_radix(int(a[0]), int(a[1])),
            "negative_radix": lambda a: nc.write_negative_radix(int(a[0]), int(a[1])),
            "balanced_ternary": lambda a: nc.write_balanced_ternary(int(a[0])),
            "decimal_text_to_fraction": lambda a: nc.decimal_text_to_fraction(a[0]),
            "float_to_fraction_exact": lambda a: nc.float_to_fraction_exact(
                float(a[0])
            ),
            "best_fraction": lambda a: nc.best_fraction(float(a[0]), int(a[1])),
            "best_fraction_exact": lambda a: nc.best_fraction_exact(
                int(a[0]), int(a[1]), int(a[2])
            ),
            "best_fraction_text": lambda a: nc.best_fraction_text(a[0], int(a[1])),
            "nearest_fraction_of": lambda a: nc.nearest_fraction_of(
                float(a[0]), int(a[1])
            ),
            "nearest_fraction_error": lambda a: nc.nearest_fraction_error(
                float(a[0]), int(a[1])
            ),
            "write_mixed": lambda a: nc.write_mixed(int(a[0]), int(a[1])),
            "write_fraction": lambda a: nc.write_fraction(int(a[0]), int(a[1])),
            "parse_fraction": lambda a: nc.parse_fraction(a[0]),
            "is_terminating_decimal": lambda a: nc.is_terminating_decimal(int(a[0])),
            "decimal_digits_needed": lambda a: nc.decimal_digits_needed(int(a[0])),
            "fraction_to_decimal_text": lambda a: nc.fraction_to_decimal_text(
                int(a[0]), int(a[1]), int(a[2]), a[3]
            ),
            "write_feet_inches": lambda a: nc.write_feet_inches(float(a[0]), int(a[1])),
        }
        counts = dict.fromkeys(calls, 0)
        readers = {
            "cardinal": lambda text, _a: nc.parse_cardinal(text),
            "radix": lambda text, a: nc.parse_radix(text, int(a[1])),
            "negative_radix": lambda text, a: nc.parse_negative_radix(text, int(a[1])),
            "balanced_ternary": lambda text, _a: nc.parse_balanced_ternary(text),
        }
        for name, arguments, oracle, *_ in FRESH:
            with self.subTest(function=name, arguments=arguments):
                args = arguments.split(";")
                got = calls[name](args)
                if name in readers:
                    assert readers[name](oracle, args) == int(args[0])
                if name == "roman_text":
                    assert nc.write_roman(int(oracle)) == args[0]
                if name == "nearest_fraction_error":
                    reference = float(oracle)
                    bits = struct.unpack(">Q", struct.pack(">d", reference))[0]
                    binade = struct.unpack(
                        ">d", struct.pack(">Q", bits & (0x7FF << 52))
                    )[0]
                    ulp = max(
                        binade * 2.0**-52, float.fromhex("0x0.0000000000001p-1022")
                    )
                    assert math.isfinite(got)
                    assert abs(got - reference) <= ulp
                elif name.startswith("best_fraction"):
                    assert fresh_text(got) in oracle.split("|")
                else:
                    assert fresh_text(got) == oracle
                counts[name] += 1
        for name, count in counts.items():
            assert count >= 50, (name, count)


def fresh_text(value: object) -> str:
    """Encode binding results in the independent oracle table format."""
    if isinstance(value, Fraction):
        return f"{value.numerator}/{value.denominator}"
    if isinstance(value, bool):
        return str(value).lower()
    if isinstance(value, tuple):
        if len(value) == 2:
            return f"{value[0]}|{'exact' if value[1] else 'inexact'}"
        return ",".join(map(str, value))
    return str(value)


if __name__ == "__main__":
    unittest.main()
