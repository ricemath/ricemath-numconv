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
from pyrmathnumconv import _binding

if TYPE_CHECKING:
    from collections.abc import Callable

__all__ = ["FreshFractionRows", "WriteErrorMapping"]

ROOT = Path(__file__).resolve().parents[2]
FRESH = [
    line.split("\t")
    for line in (ROOT / "tests/sverif/generated/fresh_points.tsv").read_text().splitlines()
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
        detail = vars(_binding)["_Detail"](
            5,
            ctypes.addressof(name),
            8,
            ctypes.addressof(reason),
            17,
            0,
            0,
        )
        error = rejected(lambda: vars(_binding)["_check"](5, detail))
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
            "roman_text": ("parse_roman", "s"),
            "cardinal": ("write_cardinal", "i"),
            "ordinal": ("write_ordinal", "i"),
            "ordinal_number": ("write_ordinal_number", "i"),
            "radix": ("write_radix", "ii"),
            "negative_radix": ("write_negative_radix", "ii"),
            "balanced_ternary": ("write_balanced_ternary", "i"),
            "decimal_text_to_fraction": ("decimal_text_to_fraction", "s"),
            "float_to_fraction_exact": ("float_to_fraction_exact", "f"),
            "best_fraction": ("best_fraction", "fi"),
            "best_fraction_exact": ("best_fraction_exact", "iii"),
            "best_fraction_text": ("best_fraction_text", "si"),
            "nearest_fraction_of": ("nearest_fraction_of", "fi"),
            "nearest_fraction_error": ("nearest_fraction_error", "fi"),
            "write_mixed": ("write_mixed", "ii"),
            "write_fraction": ("write_fraction", "ii"),
            "parse_fraction": ("parse_fraction", "s"),
            "is_terminating_decimal": ("is_terminating_decimal", "i"),
            "decimal_digits_needed": ("decimal_digits_needed", "i"),
            "fraction_to_decimal_text": ("fraction_to_decimal_text", "iiis"),
            "write_feet_inches": ("write_feet_inches", "fi"),
        }
        counts = dict.fromkeys(calls, 0)
        readers = {
            "cardinal": nc.parse_cardinal,
            "radix": nc.parse_radix,
            "negative_radix": nc.parse_negative_radix,
            "balanced_ternary": nc.parse_balanced_ternary,
        }
        convert = {"i": int, "f": float, "s": str}
        for name, arguments, oracle, *_ in FRESH:
            with self.subTest(function=name, arguments=arguments):
                args = arguments.split(";")
                method, kinds = calls[name]
                values = [convert[kind](arg) for kind, arg in zip(kinds, args, strict=True)]
                got = getattr(nc, method)(*values)
                if name in readers:
                    assert readers[name](oracle, *values[1:]) == int(args[0])
                if name == "roman_text":
                    assert nc.write_roman(int(oracle)) == args[0]
                if name == "nearest_fraction_error":
                    reference = float(oracle)
                    bits = struct.unpack(">Q", struct.pack(">d", reference))[0]
                    binade = struct.unpack(">d", struct.pack(">Q", bits & (0x7FF << 52)))[0]
                    ulp = max(binade * 2.0**-52, float.fromhex("0x0.0000000000001p-1022"))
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
