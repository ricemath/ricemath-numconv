"""Checks spec/*.yaml against the public functions of src/ (standard library only).

Fails when a public function is in no spec, when a spec names a function that does not exist,
when a key is missing, or when a validation test file does not exist.
Run: python3 -I tools/check_specs.py
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODULES = ["src/parse.rs", "src/radix.rs", "src/roman.rs", "src/words.rs"]
KEYS = ["name", "module", "status", "functions", "signatures", "summary", "fixture",
        "formula", "range_note", "citations", "validation", "types"]
LISTS = {"functions", "citations", "validation", "types"}


def parse(text: str) -> dict:
    """Reads the small YAML subset of the spec files."""
    out: dict = {}
    key = None
    for line in text.splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        top = re.match(r"^([a-z_]+):\s*(.*)$", line)
        if top and not line.startswith(" "):
            key, val = top.group(1), top.group(2).strip()
            if val == "|":
                out[key] = ""
            elif val == "":
                out[key] = []
            else:
                out[key] = val.strip('"')
            continue
        if key is None:
            raise ValueError("line before first key")
        if isinstance(out[key], str):
            out[key] += line.strip() + "\n"
            continue
        item = re.match(r"^  - (?:([a-z_]+):\s*(.*)|(.*))$", line)
        if item:
            if item.group(1):
                out[key].append({item.group(1): item.group(2).strip().strip('"')})
            else:
                out[key].append(item.group(3).strip().strip('"'))
            continue
        more = re.match(r"^    ([a-z_]+):\s*(.*)$", line)
        if more and out[key] and isinstance(out[key][-1], dict):
            out[key][-1][more.group(1)] = more.group(2).strip().strip('"')
            continue
        raise ValueError(f"cannot read line: {line}")
    return out


def public_functions() -> set:
    """The `pub fn` names of the four modules that the crate root exports."""
    lib = (ROOT / "src/lib.rs").read_text()
    names = set()
    for module in MODULES:
        stem = Path(module).stem
        exported = re.search(rf"^pub mod {stem};", lib, re.M)
        for name in re.findall(r"^pub fn (\w+)", (ROOT / module).read_text(), re.M):
            if exported or re.search(rf"\b{name}\b", lib):
                names.add(name)
    return names


def main() -> int:
    faults = []
    known = public_functions()
    seen = set()
    for path in sorted((ROOT / "spec").glob("*.yaml")):
        try:
            spec = parse(path.read_text())
        except ValueError as err:
            faults.append(f"{path.name}: {err}")
            continue
        for key in KEYS:
            if not spec.get(key):
                faults.append(f"{path.name}: key {key} is missing")
        for fn in spec.get("functions", []):
            seen.add(fn)
            if fn not in known:
                faults.append(f"{path.name}: function {fn} does not exist")
        for entry in spec.get("validation", []):
            if not isinstance(entry, dict) or not all(k in entry for k in ("route", "what", "test")):
                faults.append(f"{path.name}: a validation entry needs route, what and test")
            elif not (ROOT / entry["test"]).is_file():
                faults.append(f"{path.name}: test file {entry['test']} does not exist")
        for entry in spec.get("citations", []):
            if not isinstance(entry, dict) or not all(k in entry for k in ("source", "locator", "read")):
                faults.append(f"{path.name}: a citation needs source, locator and read")
    for fn in sorted(known - seen):
        faults.append(f"public function {fn} is in no spec")
    if faults:
        print("\n".join(faults))
        return 1
    print(f"specs: ok, {len(seen)} functions")
    return 0


if __name__ == "__main__":
    sys.exit(main())
