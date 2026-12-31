"""Check Python type dispatch against every entry in the shared form register."""

from __future__ import annotations

import csv
import ctypes
import inspect
import sys
import unittest
from contextlib import contextmanager
from fractions import Fraction
from pathlib import Path
from typing import TYPE_CHECKING, cast
from unittest.mock import patch

import pyrmathnumconv as nc
from pyrmathnumconv import _number_forms

if TYPE_CHECKING:
    from collections.abc import Callable, Iterator

ROOT = Path(__file__).resolve().parents[2]


@contextmanager
def raises(expected: type[Exception]) -> Iterator[list[Exception]]:
    """Require the named error without a third-party test dependency."""
    caught: list[Exception] = []
    try:
        yield caught
    except expected as error:
        caught.append(error)
        return
    message = f"expected {expected.__name__}"
    raise AssertionError(message)


class Float32:
    """Stand in for an already imported NumPy scalar without a test dependency."""

    def __init__(self, value: float) -> None:
        """Round once to IEEE binary32 through the standard library."""
        self.value = ctypes.c_float(value).value

    def __float__(self) -> float:
        """Return the stored binary32 value as a Python float."""
        return self.value


class NumberFormsTests(unittest.TestCase):
    """Given registered forms, when called, then dispatch and limits agree."""

    def test_examples_and_coverage(self) -> None:
        """Given every indexed form, when its example runs, then the binding carries it."""
        with (ROOT / "docs/number-forms.tsv").open() as source:
            rows = list(csv.DictReader(source, delimiter="\t"))
        page = (ROOT / "python/README.md").read_text()
        for row in rows:
            name = row["function"]
            supported = {form for form in ("f32", "ratio", "integer") if row[form] != "-"}
            assert set(_number_forms.FORMS.get(name, ())) == supported, name
            if not supported:
                if row["f64"] != "-":
                    assert f"`{name}`" in page.split("## Number types")[1].split("\n## ")[0]
                continue
            values = row["example"].split(",")
            x, tail = float(values[0]), [int(v) for v in values[1:]]
            function = getattr(nc, name)
            assert function.__module__ == nc.__name__
            expected = function(x, *tail)
            for value in (int(x), Fraction(values[0].strip())):
                result = function(value, *tail)
                plain = function(float(value), *tail)
                if isinstance(plain, tuple):
                    whole, num, den = plain
                    plain = Fraction(whole) + Fraction(num, den)
                assert result == plain, (name, value)
                assert isinstance(result, Fraction)
            with patch.dict(sys.modules, {"numpy": type("Numpy", (), {"float32": Float32})}):
                small = Float32(x)
                got = function(small, *tail)
                plain = function(float(small), *tail)
                if isinstance(got, float):
                    plain = ctypes.c_float(plain).value
                assert got == plain, (name, got, plain)
            assert function(x, *tail) == expected
            assert next(iter(inspect.signature(function).parameters)) == "x"

    def test_rounded_integer_rejects_loss(self) -> None:
        """Given 2**53+1, when rounded forms run, then each rejects lost bits."""
        for function, tail in (
            (nc.float_to_fraction_exact, ()),
            (nc.best_fraction, (10,)),
            (nc.nearest_fraction_of, (16,)),
            (nc.nearest_fraction_error, (16,)),
        ):
            for value in (2**53 + 1, -(2**53 + 1), Fraction(2**53 + 1)):
                with self.subTest(function=function.__name__, value=value), raises(nc.NumconvError):
                    function(value, *tail)
            for value in (True, False):
                with raises(nc.NumconvError):
                    function(value, *tail)
            with raises(nc.NumconvOverflowError):
                function(2**64, *tail)

    def test_zero_and_f32_range(self) -> None:
        """Given zero limits or f32 overflow, when called, then the input is refused."""
        with raises(ZeroDivisionError):
            Fraction(1, 0)
        for function in (nc.best_fraction, nc.nearest_fraction_of, nc.nearest_fraction_error):
            for x in (0.5, 1, Fraction(1, 2)):
                with raises(nc.NumconvError):
                    function(x, 0)
        with patch.dict(sys.modules, {"numpy": type("Numpy", (), {"float32": Float32})}):
            for function, tail in (
                (nc.float_to_fraction_exact, ()),
                (nc.best_fraction, (10,)),
                (nc.nearest_fraction_of, (16,)),
                (nc.nearest_fraction_error, (16,)),
            ):
                with raises(nc.NumconvError):
                    function(Float32(1e40), *tail)

    def test_ratio_edges_and_error_names(self) -> None:
        """Given ratio limits and signs, when called, then values and errors stay checked."""
        assert nc.float_to_fraction_exact(-(2**63)) == Fraction(-(2**63))
        assert nc.best_fraction(Fraction(-3, 8), 10) == Fraction(-3, 8)
        assert nc.nearest_fraction_of(Fraction(-23, 10), 16) == Fraction(-37, 16)
        for value in (Fraction(1, 2**63), Fraction(1, 2**63 - 1)):
            with raises(nc.NumconvOverflowError):
                nc.float_to_fraction_exact(value)
        for value in (1, Fraction(1, 2), 0.5):
            with raises(nc.NumconvError) as caught:
                nc.best_fraction(value, 0)
            assert isinstance(caught[0], nc.NumconvError)
            assert caught[0].name == "max_denominator"
        for value in ("0.5", object(), [0.5]):
            with raises(nc.NumconvError):
                cast("Callable[[object], object]", nc.float_to_fraction_exact)(value)

    def test_no_numpy_import(self) -> None:
        """Given no NumPy module, when plain and ratio calls run, then none is imported."""
        with patch.dict(sys.modules):
            sys.modules.pop("numpy", None)
            assert nc.best_fraction(0.375, 10) == Fraction(3, 8)
            assert nc.best_fraction(Fraction(3, 8), 10) == Fraction(3, 8)
            assert "numpy" not in sys.modules
