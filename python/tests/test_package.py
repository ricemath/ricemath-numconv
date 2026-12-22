"""Check the installed wheel against the Rust surface and oracle fixtures."""
from __future__ import annotations

import concurrent.futures
import doctest
import inspect
from pathlib import Path
import re
import unittest
from typing import get_type_hints

import pyrmathnumconv as nc

ROOT = Path(__file__).resolve().parents[2]


class PackageTests(unittest.TestCase):
    def test_public_coverage(self) -> None:
        """Given Rust functions, when inspected, then Python documents and types each."""
        names = set()
        for source in (ROOT / "src").glob("*.rs"):
            names.update(re.findall(r"pub fn (\w+)\(", source.read_text()))
        self.assertEqual(len(names), 12)
        self.assertEqual(set(nc.__all__) - {"NumconvError", "NumconvOverflowError"}, names)
        for name in names:
            function = getattr(nc, name)
            signature = inspect.signature(function)
            hints = get_type_hints(function)
            self.assertEqual(set(hints), set(signature.parameters) | {"return"})
            self.assertIn(">>>", inspect.getdoc(function))
            self.assertNotIn("out", signature.parameters)
        failures, attempted = doctest.testmod(nc)
        self.assertEqual(failures, 0)
        self.assertGreaterEqual(attempted, 12)

    def replay(self) -> int:
        count = 0
        lines = (ROOT / "tests/fixtures/values.tsv").read_text().splitlines()[2:]
        for line in lines:
            function, arguments, error, value, _scale = line.split("\t")
            args = arguments.split(";")
            count += 1
            if function.startswith("parse_"):
                with self.assertRaises(nc.NumconvError) as caught:
                    getattr(nc, function)(args[0])
                self.assertEqual(caught.exception.kind, error)
                self.assertTrue(caught.exception.name)
                self.assertTrue(caught.exception.reason)
                continue
            converted = [int(arg) for arg in args]
            rendered = getattr(nc, "write_" + function)(*converted)
            self.assertEqual(rendered, value, line)
            reader = getattr(nc, "parse_" + function, None)
            if reader:
                self.assertEqual(reader(value, *converted[1:]), converted[0], line)
        self.assertGreater(count, 4000)
        return count

    def test_fixtures(self) -> None:
        """Given oracle fixtures, when replayed, then writers and parsers agree."""
        self.replay()

    def test_four_threads(self) -> None:
        """Given four callers, when fixtures replay in parallel, then results agree."""
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            results = list(pool.map(lambda _: self.replay(), range(4)))
        self.assertEqual(len(set(results)), 1)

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
                with self.assertRaises(nc.NumconvError) as caught:
                    function(*args)
                error = caught.exception
                self.assertIsInstance(error, category)
                self.assertEqual((error.kind, error.name), (kind, name))
                self.assertTrue(error.reason)
                self.assertEqual(str(error), f"{error.name}: {error.reason}")
        self.assertEqual(nc.write_roman(value=4), "IV")

    def test_boundaries_and_keywords(self) -> None:
        for value in (-(2**127), -1, 0, 1, 2**127 - 1):
            self.assertEqual(nc.parse_cardinal(text=nc.write_cardinal(value=value)), value)
            for base in range(2, 37):
                for writer, parser in ((nc.write_radix, nc.parse_radix),
                                       (nc.write_negative_radix, nc.parse_negative_radix)):
                    self.assertEqual(parser(text=writer(value=value, base=base), base=base), value)
            self.assertEqual(nc.parse_balanced_ternary(text=nc.write_balanced_ternary(value=value)), value)
        self.assertTrue(nc.write_ordinal_number(value=2**128 - 1).endswith("th"))
        self.assertTrue(nc.write_ordinal(value=2**128 - 1))
        with self.assertRaises(nc.NumconvError):
            nc.parse_roman(text="I\x00V")
