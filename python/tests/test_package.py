"""Check the installed wheel against the Rust surface and oracle fixtures."""

from __future__ import annotations

import concurrent.futures
import doctest
import importlib
import inspect
import re
import sys
import tempfile
import unittest
import zipfile
from functools import partial
from pathlib import Path
from typing import TYPE_CHECKING, get_type_hints

import pyrmathnumconv as nc

if TYPE_CHECKING:
    from collections.abc import Callable

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "python"))
build_backend = importlib.import_module("build_backend")


def rejected(call: Callable[[], object]) -> nc.NumconvError:
    """Return the structured error, or fail if the call succeeds."""
    try:
        call()
    except nc.NumconvError as error:
        return error
    message = "expected NumconvError"
    raise AssertionError(message)


class PackageTests(unittest.TestCase):
    """Exercise the public wheel through its documented Python API."""

    def test_public_coverage(self) -> None:
        """Given Rust functions, when inspected, then Python documents and types each."""
        names = set()
        parameters = {}
        for source in [*(ROOT / "src").glob("*.rs"), ROOT / "src/fraction/exact.rs"]:
            for name, arguments in re.findall(
                r"pub fn (\w+)(?:<[^>]+>)?\(([^)]*)\)",
                source.read_text(),
            ):
                if name.endswith("_u"):
                    continue  # forms with a standard deviation are Rust only; the languages come later
                names.add(name)
                parameters[name] = [
                    arg.split(":")[0].strip().removeprefix("mut ")
                    for arg in arguments.split(",")
                    if arg.strip() and arg.split(":")[0].strip() not in {"out", "work", "scratch"}
                ]
        assert len(names) == 26
        assert set(nc.__all__) - {"NumconvError", "NumconvOverflowError"} == names
        for name in names:
            function = getattr(nc, name)
            signature = inspect.signature(function)
            hints = get_type_hints(function)
            assert set(hints) == set(signature.parameters) | {"return"}
            doc = inspect.getdoc(function)
            assert doc is not None
            assert ">>>" in doc
            assert list(signature.parameters) == parameters[name]
        failures, attempted = doctest.testmod(nc)
        assert failures == 0
        assert attempted >= 26

    def replay(self) -> int:
        """Replay each fixture and the inverse conversion where one exists."""
        count = 0
        lines = (ROOT / "tests/fixtures/values.tsv").read_text().splitlines()[2:]
        for line in lines:
            function, arguments, error, value, _scale = line.split("\t")
            args = arguments.split(";")
            count += 1
            if function.startswith("parse_"):
                caught = rejected(partial(getattr(nc, function), args[0]))
                assert caught.kind == error
                assert caught.name
                assert caught.reason
                continue
            converted = [int(arg) for arg in args]
            rendered = getattr(nc, "write_" + function)(*converted)
            assert rendered == value, line
            reader = getattr(nc, "parse_" + function, None)
            if reader:
                assert reader(value, *converted[1:]) == converted[0], line
        assert count > 4000
        return count

    def test_license_files_resolve(self) -> None:
        """Given the built wheel, when METADATA is read, then each License-File is in the wheel."""
        with tempfile.TemporaryDirectory() as directory:
            filename = build_backend.build_wheel(directory)
            with zipfile.ZipFile(Path(directory) / filename) as wheel:
                names = set(wheel.namelist())
                info = next(name for name in names if name.endswith(".dist-info/METADATA"))
                metadata = wheel.read(info).decode()
        dist_info = info.rsplit("/", 1)[0]
        values = re.findall(r"^License-File: (.+)$", metadata, re.MULTILINE)
        assert sorted(values) == ["LICENSE-APACHE", "LICENSE-MIT", "NOTICE"]
        for value in values:
            assert f"{dist_info}/licenses/{value}" in names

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
                error = rejected(partial(function, *args))
                assert isinstance(error, category)
                assert (error.kind, error.name) == (kind, name)
                assert error.reason
                assert str(error) == f"{error.name}: {error.reason}"
        assert nc.write_roman(value=4) == "IV"

    def test_boundaries_and_keywords(self) -> None:
        """Check signed bounds in every base and each public keyword."""
        for value in (-(2**127), -1, 0, 1, 2**127 - 1):
            assert nc.parse_cardinal(text=nc.write_cardinal(value=value)) == value
            for base in range(2, 37):
                for writer, parser in (
                    (nc.write_radix, nc.parse_radix),
                    (nc.write_negative_radix, nc.parse_negative_radix),
                ):
                    assert parser(text=writer(value=value, base=base), base=base) == value
            assert nc.parse_balanced_ternary(text=nc.write_balanced_ternary(value=value)) == value
        assert nc.write_ordinal_number(value=2**128 - 1).endswith("th")
        assert nc.write_ordinal(value=2**128 - 1)
        rejected(lambda: nc.parse_roman(text="I\x00V"))
