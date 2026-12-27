"""Cover the Write error mapping and write_fraction / best_fraction_exact on fresh oracle rows."""

from __future__ import annotations

import ctypes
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


if __name__ == "__main__":
    unittest.main()
