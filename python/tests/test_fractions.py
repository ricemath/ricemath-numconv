"""Replay tests/fixtures/fraction.tsv through the wheel and test invalid input."""

from __future__ import annotations

import doctest
import unittest
from fractions import Fraction
from pathlib import Path
from typing import TYPE_CHECKING

import pyrmathnumconv as nc

if TYPE_CHECKING:
    from collections.abc import Callable

ROOT = Path(__file__).resolve().parents[2]
ROWS = [
    line.split("\t") for line in (ROOT / "tests/fixtures/fraction.tsv").read_text().splitlines()[2:]
]


def rows(function: str) -> list[list[str]]:
    """Return the fixture rows of one function as columns."""
    found = [row for row in ROWS if row[0] == function]
    assert found, function
    return found


def rejected(call: Callable[[], object]) -> nc.NumconvError:
    """Return the structured error, or fail if the call succeeds."""
    try:
        call()
    except nc.NumconvError as error:
        return error
    message = "expected NumconvError"
    raise AssertionError(message)


def pair(text: str) -> Fraction:
    """Read 'n/d' from a fixture value."""
    return Fraction(text)


class FractionTests(unittest.TestCase):
    """Given the oracle rows, when replayed, then each function agrees."""

    def test_text_and_double_functions(self) -> None:
        """Given exact rows, when replayed, then the Fraction results are equal."""
        for _, args, _, value, _ in rows("decimal_text_to_fraction"):
            assert nc.decimal_text_to_fraction(args) == pair(value), args
        for _, args, _, value, _ in rows("float_to_fraction_exact"):
            assert nc.float_to_fraction_exact(float(args)) == pair(value), args
        for _, args, _, value, _ in rows("best_fraction"):
            x, limit = args.split(";")
            got = nc.best_fraction(float(x), int(limit))
            assert any(got == pair(v) for v in value.split("|")), args
            exact = nc.float_to_fraction_exact(float(x))
            again = nc.best_fraction_exact(exact.numerator, exact.denominator, int(limit))
            assert again == got, args
        for _, args, _, value, _ in rows("best_fraction_text"):
            text, limit = args.split(";")
            assert nc.best_fraction_text(text, int(limit)) == pair(value), args

    def test_parts_and_text(self) -> None:
        """Given tape rows, when replayed, then parts, errors and text agree."""
        for _, args, _, value, _ in rows("nearest_fraction_of"):
            x, den = args.split(";")
            assert ",".join(map(str, nc.nearest_fraction_of(float(x), int(den)))) == value
        for _, args, _, value, _ in rows("nearest_fraction_error"):
            x, den = args.split(";")
            got = nc.nearest_fraction_error(float(x), int(den))
            assert abs(got - float(value)) <= 1e-15 * abs(float(x)) + 1e-300, args
        for _, args, _, value, _ in rows("write_feet_inches"):
            x, den = args.split(";")
            assert nc.write_feet_inches(float(x), int(den)) == value, args
        for _, args, _, value, _ in rows("write_mixed"):
            num, den = args.split(";")
            assert nc.write_mixed(int(num), int(den)) == value, args
            assert nc.parse_fraction(nc.write_fraction(int(num), int(den))) == Fraction(
                int(num), int(den)
            )

    def test_parse_and_decimal(self) -> None:
        """Given parse and decimal rows, when replayed, then values and errors agree."""
        for _, args, error, value, _ in rows("parse_fraction"):
            if error:
                rejected(lambda text=args: nc.parse_fraction(text))
            else:
                assert nc.parse_fraction(args) == pair(value), args
        for _, args, _, value, _ in rows("is_terminating_decimal"):
            assert nc.is_terminating_decimal(int(args)) is (value == "true"), args
        for _, args, _, value, _ in rows("decimal_digits_needed"):
            assert nc.decimal_digits_needed(int(args)) == int(value), args
        for _, args, _, value, scale in rows("fraction_to_decimal_text"):
            num, den, digits, mode = args.split(";")
            got = nc.fraction_to_decimal_text(int(num), int(den), int(digits), mode)
            assert got == (value, scale == "exact"), args

    def test_invalid_input(self) -> None:
        """Given invalid input, when called, then NumconvError carries kind and name."""
        error = rejected(lambda: nc.parse_fraction("1/0"))
        assert error.kind == "invalid"
        assert error.name
        rejected(lambda: nc.best_fraction(float("nan"), 10))
        rejected(lambda: nc.best_fraction(1.5, 0))
        rejected(lambda: nc.fraction_to_decimal_text(1, 3, 2, "up"))
        rejected(lambda: nc.decimal_digits_needed(3))
        assert rejected(lambda: nc.write_mixed(1 << 127, 1)).kind == "overflow"
        assert rejected(lambda: nc.best_fraction(1e-300, 10)).kind == "overflow"

    def test_examples(self) -> None:
        """Given the docstring examples, when run, then each prints its result."""
        result = doctest.testmod(nc)
        assert result.failed == 0


if __name__ == "__main__":
    unittest.main()
