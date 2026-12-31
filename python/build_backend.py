"""Build a platform wheel offline with Rust and the Python standard library."""

from __future__ import annotations

import base64
import csv
import hashlib
import io
import re
import sys
import sysconfig
import tarfile
import zipfile
from pathlib import Path

__all__ = ["build_sdist", "build_wheel"]

HERE = Path(__file__).resolve().parent
ROOT = HERE if (HERE / "python").is_dir() else HERE.parent
PACKAGE = ROOT / "python"
VERSION = "0.1.0"
DIST = f"pyrmathnumconv-{VERSION}"
INFO = f"{DIST}.dist-info"


def library_name() -> str:
    """Return the native shared library name for this operating system."""
    if sys.platform == "win32":
        return "ricemath_numconv_capi.dll"
    if sys.platform == "darwin":
        return "libricemath_numconv_capi.dylib"
    return "libricemath_numconv_capi.so"


def build_wheel(
    wheel_directory: str,
    config_settings: dict[str, str] | None = None,
    metadata_directory: str | None = None,
) -> str:
    """Bundle the built C library with Python code and both licences."""
    del config_settings, metadata_directory
    version = re.search(r'^version = "([^"]+)"', (ROOT / "Cargo.toml").read_text(), re.MULTILINE)
    if version is None or version[1] != VERSION:
        message = "Python and Cargo versions differ"
        raise RuntimeError(message)
    library = PACKAGE / "pyrmathnumconv" / "_lib" / library_name()
    if not library.is_file():
        library = ROOT / "target" / "release" / library_name()
    if not library.is_file():
        message = (
            "build the C library first: "
            "cargo build --offline --locked --release -p ricemath-numconv-capi"
        )
        raise RuntimeError(message)
    platform = sysconfig.get_platform().replace("-", "_").replace(".", "_")
    tag = f"py3-none-{platform}"
    filename = f"{DIST}-{tag}.whl"
    output = Path(wheel_directory)
    output.mkdir(parents=True, exist_ok=True)
    entries = {
        "pyrmathnumconv/__init__.py": (PACKAGE / "pyrmathnumconv/__init__.py").read_bytes(),
        "pyrmathnumconv/py.typed": b"",
        "pyrmathnumconv/assistant.json": (PACKAGE / "pyrmathnumconv/assistant.json").read_bytes(),
        f"pyrmathnumconv/{library_name()}": library.read_bytes(),
        f"{INFO}/licenses/LICENSE-MIT": (PACKAGE / "LICENSE-MIT").read_bytes(),
        f"{INFO}/licenses/LICENSE-APACHE": (PACKAGE / "LICENSE-APACHE").read_bytes(),
        f"{INFO}/licenses/NOTICE": (PACKAGE / "NOTICE").read_bytes(),
        f"{INFO}/WHEEL": (
            f"Wheel-Version: 1.0\nGenerator: pyrmathnumconv\nRoot-Is-Purelib: false\nTag: {tag}\n"
        ).encode(),
        f"{INFO}/METADATA": (
            f"Metadata-Version: 2.4\nName: pyrmathnumconv\nVersion: {VERSION}\n"
            "Summary: Number text conversions through the C library\n"
            "Requires-Python: >=3.10\nLicense-Expression: MIT OR Apache-2.0\n"
            "License-File: LICENSE-MIT\nLicense-File: LICENSE-APACHE\nLicense-File: NOTICE\n"
            "Description-Content-Type: text/markdown\n\n" + (PACKAGE / "README.md").read_text()
        ).encode(),
    }
    for module in sorted((PACKAGE / "pyrmathnumconv").glob("_*.py*")):
        entries[f"pyrmathnumconv/{module.name}"] = module.read_bytes()
    record = io.StringIO(newline="")
    writer = csv.writer(record, lineterminator="\n")
    for path, data in entries.items():
        digest = base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=").decode()
        writer.writerow([path, "sha256=" + digest, len(data)])
    writer.writerow([f"{INFO}/RECORD", "", ""])
    entries[f"{INFO}/RECORD"] = record.getvalue().encode()
    with zipfile.ZipFile(output / filename, "w", compression=zipfile.ZIP_DEFLATED) as wheel:
        for path, data in entries.items():
            wheel.writestr(path, data)
    return filename


def build_sdist(
    sdist_directory: str,
    config_settings: dict[str, str] | None = None,
) -> str:
    """Build source files with the Rust workspace needed for an offline wheel."""
    del config_settings
    filename = f"{DIST}.tar.gz"
    output = Path(sdist_directory)
    output.mkdir(parents=True, exist_ok=True)
    with tarfile.open(output / filename, "w:gz") as archive:
        for folder in ("src", "capi", "wasm", "python"):
            for path in sorted((ROOT / folder).rglob("*")):
                if path.is_file() and not {"__pycache__", ".ruff_cache"} & set(path.parts):
                    archive.add(path, arcname=f"{DIST}/{path.relative_to(ROOT)}")
        for name in ("Cargo.toml", "Cargo.lock", "LICENSE-MIT", "LICENSE-APACHE", "README.md"):
            archive.add(ROOT / name, arcname=f"{DIST}/{name}")
        # The source distribution root is the Python build project.
        for name in ("pyproject.toml", "build_backend.py"):
            archive.add(PACKAGE / name, arcname=f"{DIST}/{name}")
    return filename


if __name__ == "__main__":
    print(build_wheel(sys.argv[1]))
