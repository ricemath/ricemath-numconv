"""Check the installed wheel against the Rust surface and oracle fixtures."""
from __future__ import annotations

import concurrent.futures
import doctest
import inspect
import re
import unittest
from pathlib import Path
from typing import get_type_hints

import pyrmathnumconv as nc
import pytest

ROOT = Path(__file__).resolve().parents[2]


class PackageTests(unittest.TestCase):
    def test_public_coverage(self) -> None:
        """Given Rust functions, when inspected, then Python documents and types each."""
        names = set()
        for source in (ROOT / "src").glob("*.rs"):
            names.update(re.findall(r"pub fn (\w+)\(", source.read_text()))
        assert len(names) == 12
        assert set(nc.__all__) - {"NumconvError", "NumconvOverflowError"} == names
        for name in names:
            function = getattr(nc, name)
            signature = inspect.signature(function)
            hints = get_type_hints(function)
            assert set(hints) == set(signature.parameters) | {"return"}
            assert ">>>" in inspect.getdoc(function)
            assert "out" not in signature.parameters
        failures, attempted = doctest.testmod(nc)
        assert failures == 0
        assert attempted >= 12

    def replay(self) -> int:
        count = 0
        lines = (ROOT / "tests/fixtures/values.tsv").read_text().splitlines()[2:]
        for line in lines:
            function, arguments, error, value, _scale = line.split("\t")
            args = arguments.split(";")
            count += 1
            if function.startswith("parse_"):
                with pytest.raises(nc.NumconvError) as caught:
                    getattr(nc, function)(args[0])
                assert caught.value.kind == error
                assert caught.value.name
                assert caught.value.reason
                continue
            converted = [int(arg) for arg in args]
            rendered = getattr(nc, "write_" + function)(*converted)
            assert rendered == value, line
            reader = getattr(nc, "parse_" + function, None)
            if reader:
                assert reader(value, *converted[1:]) == converted[0], line
        assert count > 4000
        return count

    def test_fixtures(self) -> None:
        """Given oracle fixtures, when replayed, then writers and parsers agree."""
        self.replay()

    def test_four_threads(self) -> None:
        """Given four callers, when fixtures replay in parallel, then results agree."""
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            results = list(pool.map(lambda _: self.replay(), range(4)))
        assert len(set(results)) == 1

    def test_errors(self) -> None:
        """Given rejected inputs, when called, then errors retain C detail."""
        cases = [
            (nc.write_roman, (0,), "invalid", "value", ValueError),
            (nc.write_roman, (4000,), "invalid", "value", ValueError),
            (nc.parse_roman, ("IIII",), "invalid", "text", ValueError),
            (nc.parse_radix, ("2", 2), "invalid", "text", ValueError),
            (nc.write_radix, (1, 1), "invalid", "base", ValueError),
            (nc.write_radix, (1, 2**32), "invalid", "base", ValueError),
            (nc.write_cardinal, (2**127,), "overflow", "value", OverflowError),
            (nc.write_ordinal, (-1,), "overflow", "value", OverflowError),
            (nc.parse_radix, ("1" * 129, 2), "overflow", "parse_radix", OverflowError),
            (nc.write_cardinal, (1.5,), "invalid", "value", ValueError),
            (nc.parse_cardinal, (123,), "invalid", "text", ValueError),
            (nc.parse_roman, ("\ud800",), "invalid", "text", ValueError),
        ]
        for function, args, kind, name, category in cases:
            with self.subTest(function=function.__name__, args=args):
                with pytest.raises(nc.NumconvError) as caught:
                    function(*args)
                error = caught.value
                assert isinstance(error, category)
                assert (error.kind, error.name) == (kind, name)
                assert error.reason
                assert str(error) == f"{error.name}: {error.reason}"
        assert nc.write_roman(value=4) == "IV"

    def test_boundaries_and_keywords(self) -> None:
        for value in (-(2**127), -1, 0, 1, 2**127 - 1):
            assert nc.parse_cardinal(text=nc.write_cardinal(value=value)) == value
            for base in range(2, 37):
                for writer, parser in ((nc.write_radix, nc.parse_radix),
                                       (nc.write_negative_radix, nc.parse_negative_radix)):
                    assert parser(text=writer(value=value, base=base), base=base) == value
            assert nc.parse_balanced_ternary(text=nc.write_balanced_ternary(value=value)) == value
        assert nc.write_ordinal_number(value=2 ** 128 - 1).endswith("th")
        assert nc.write_ordinal(value=2 ** 128 - 1)
        with pytest.raises(nc.NumconvError):
            nc.parse_roman(text="I\x00V")
