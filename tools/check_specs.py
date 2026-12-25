"""Checks spec/*.yaml against the public functions of src/ (standard library only).

Fails when a public function is in no spec, when a spec names a function that does not exist,
when a key is missing, or when a validation test file does not exist.
Run: python3 -I tools/check_specs.py
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODULES = ["src/fraction/exact.rs", "src/parse.rs", "src/radix.rs", "src/roman.rs", "src/words.rs"]
KEYS = ["name", "module", "status", "functions", "signatures", "summary", "fixture",
        "formula", "range_note", "citations", "validation", "types"]


def _clean(val: str) -> str:
    return val.strip().strip('"')


def _list_line(items: list, line: str) -> bool:
    """Add a list item or a continuation field; return False when the line is neither."""
    item = re.match(r"^  - (?:([a-z_]+):\s*(.*)|(.*))$", line)
    if item:
        if item.group(1):
            items.append({item.group(1): _clean(item.group(2))})
        else:
            items.append(_clean(item.group(3)))
        return True
    more = re.match(r"^    ([a-z_]+):\s*(.*)$", line)
    if more and items and isinstance(items[-1], dict):
        items[-1][more.group(1)] = _clean(more.group(2))
        return True
    return False


def _start(val: str) -> str | list:
    """Return the empty value for a new top-level key."""
    if val == "|":
        return ""
    return [] if val == "" else _clean(val)


def parse(text: str) -> dict:
    """Read the small YAML subset of the spec files."""
    out: dict = {}
    key = None
    for line in text.splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        top = re.match(r"^([a-z_]+):\s*(.*)$", line)
        if top:
            key = top.group(1)
            out[key] = _start(top.group(2).strip())
        elif key is None:
            msg = "line before first key"
            raise ValueError(msg)
        elif isinstance(out[key], str):
            out[key] += line.strip() + "\n"
        elif not _list_line(out[key], line):
            msg = f"cannot read line: {line}"
            raise ValueError(msg)
    return out


def public_functions() -> set:
    """Return the `pub fn` names of the four modules that the crate root exports."""
    lib = (ROOT / "src/lib.rs").read_text()
    names = set()
    for module in MODULES:
        stem = Path(module).stem
        exported = re.search(rf"^pub mod {stem};", lib, re.MULTILINE)
        for name in re.findall(r"^pub fn (\w+)", (ROOT / module).read_text(), re.MULTILINE):
            if exported or re.search(rf"\b{name}\b", lib):
                names.add(name)
    return names


def check_spec(path: Path, known: set, seen: set) -> list:
    """Return the faults of one spec file."""
    try:
        spec = parse(path.read_text())
    except ValueError as err:
        return [f"{path.name}: {err}"]
    faults = [f"{path.name}: key {k} is missing" for k in KEYS if not spec.get(k)]
    for fn in spec.get("functions", []):
        seen.add(fn)
        if fn not in known:
            faults.append(f"{path.name}: function {fn} does not exist")
    for entry in spec.get("validation", []):
        if not isinstance(entry, dict) or not {"route", "what", "test"} <= entry.keys():
            faults.append(f"{path.name}: a validation entry needs route, what and test")
        elif not (ROOT / entry["test"]).is_file():
            faults.append(f"{path.name}: test file {entry['test']} does not exist")
    faults.extend(
        f"{path.name}: a citation needs source, locator and read"
        for entry in spec.get("citations", [])
        if not isinstance(entry, dict) or not {"source", "locator", "read"} <= entry.keys()
    )
    return faults


def main() -> int:
    """Check every spec file and print the faults."""
    known = public_functions()
    seen: set = set()
    faults = []
    for path in sorted((ROOT / "spec").glob("*.yaml")):
        faults += check_spec(path, known, seen)
    faults += [f"public function {fn} is in no spec" for fn in sorted(known - seen)]
    if faults:
        print("\n".join(faults))
        return 1
    print(f"specs: ok, {len(seen)} functions")
    return 0


if __name__ == "__main__":
    sys.exit(main())
