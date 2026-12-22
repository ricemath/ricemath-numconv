"""Extract and test a wheel without pip or a network connection."""

from __future__ import annotations

import base64
import csv
import hashlib
import io
import re
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path


def main() -> None:
    """Check wheel metadata and run tests with only the wheel on the import path."""
    wheel_path = Path(sys.argv[1]).resolve()
    root = Path(__file__).resolve().parents[2]
    with tempfile.TemporaryDirectory() as directory:
        with zipfile.ZipFile(wheel_path) as wheel:
            names = wheel.namelist()
            info = next(name for name in names if name.endswith(".dist-info/METADATA"))
            metadata = wheel.read(info).decode()
            assert "Requires-Python: >=3.10" in metadata
            assert "Requires-Dist:" not in metadata
            version = re.search(
                r'^version = "([^"]+)"', (root / "Cargo.toml").read_text(), re.MULTILINE
            )
            assert version is not None
            assert f"Version: {version[1]}\n" in metadata
            for name in ("LICENSE-MIT", "LICENSE-APACHE"):
                archived = next(path for path in names if path.endswith("licenses/" + name))
                assert wheel.read(archived) == (root / name).read_bytes()
            assert "pyrmathnumconv/py.typed" in names
            record = next(name for name in names if name.endswith(".dist-info/RECORD"))
            for name, digest, size in csv.reader(io.StringIO(wheel.read(record).decode())):
                if name == record:
                    continue
                data = wheel.read(name)
                actual = base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=")
                assert digest == "sha256=" + actual.decode()
                assert int(size) == len(data)
            wheel.extractall(directory)
        sys.path.insert(0, directory)
        suite = unittest.defaultTestLoader.discover(str(Path(__file__).parent), pattern="test_*.py")
        result = unittest.TextTestRunner(verbosity=2).run(suite)
        if not result.wasSuccessful():
            raise SystemExit(1)


if __name__ == "__main__":
    main()
