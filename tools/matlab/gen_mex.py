"""Generate the MEX gateway table and the MATLAB wrappers from the C header.

Usage: python3 -I tools/matlab/gen_mex.py [--check | --list | --list-skipped]

Without an option the files under matlab/generated/ are written.
--check regenerates in memory and fails with a diff when a file is changed or stale.
--list prints the bound functions; --list-skipped prints the functions that are left out.
"""

from __future__ import annotations

import difflib
import re
import sys
from pathlib import Path
from typing import NoReturn

ROOT = Path(__file__).resolve().parents[2]
HEADER = ROOT / "capi" / "include" / "ricemath_numconv.h"
CARGO = ROOT / "Cargo.toml"
OUT = ROOT / "matlab" / "generated"
PACKAGE = Path("+ricemath") / "+numconv"
COPYRIGHT = "Copyright (c) 2026 Kevin J. Rice"
PREFIX = "rm_numconv_"

SCALAR = {
    "uint16_t": "U16",
    "uint32_t": "U32",
    "RmI128": "I128",
    "RmU128": "U128",
}
CTYPE = {"U16": "uint16_t", "U32": "uint32_t", "I128": "RmI128", "U128": "RmU128"}
INPUT_DOC = {
    "U16": "whole number from 0 to 65535 (double)",
    "U32": "whole number from 0 to 4294967295 (double)",
    "I128": "whole number: double up to 2^53, or decimal digit text for any value",
    "U128": "whole number, not negative: double up to 2^53, or decimal digit text",
}
SUMMARY = {
    "write_roman": "Write a whole number as a Roman numeral.",
    "write_cardinal": "Write a whole number in English cardinal words.",
    "write_ordinal": "Write a whole number in English ordinal words.",
    "write_ordinal_number": "Write a whole number as digits with an ordinal suffix.",
    "write_radix": "Write a whole number in a base from 2 to 36.",
    "write_negative_radix": "Write a whole number in a negative base.",
    "write_balanced_ternary": "Write a whole number in balanced ternary.",
    "write_mixed": "Write a fraction as a mixed number such as 133 15/26.",
    "write_fraction": "Write a fraction such as 37/16.",
    "parse_roman": "Read a Roman numeral.",
    "parse_cardinal": "Read English cardinal words.",
    "parse_radix": "Read a whole number written in a base from 2 to 36.",
    "parse_negative_radix": "Read a whole number written in a negative base.",
    "parse_balanced_ternary": "Read a whole number written in balanced ternary.",
}
STORE = {
    "U16": "result->small = out;",
    "U32": "result->small = out;",
    "I128": "result->high = (uint64_t)out.high;\n    result->low = out.low;",
    "U128": "result->high = out.high;\n    result->low = out.low;",
}

FRAC_OUT = "struct with the fields num and den (decimal digit text)"
# Functions with several inputs or outputs: C code is in matlab/src/mex_core.c (mex_special).
# Each entry is (arguments, result name, summary, input lines, output line).
SPECIAL = {
    "decimal_text_to_fraction": (
        ["text"],
        "frac",
        "Read a decimal text such as 1.50 as an exact fraction.",
        ["text   char row vector"],
        FRAC_OUT,
    ),
    "float_to_fraction_exact": (
        ["x"],
        "frac",
        "Write a double as the exact fraction of its bits.",
        ["x      real double scalar"],
        FRAC_OUT,
    ),
    "best_fraction": (
        ["x", "max_den"],
        "frac",
        "Find the nearest fraction with a denominator up to a limit.",
        [
            "x      real double scalar",
            "max_den whole number from 1 (double or digit text)",
        ],
        FRAC_OUT,
    ),
    "best_fraction_exact": (
        ["num", "den", "max_den"],
        "frac",
        "Reduce an exact fraction to a denominator up to a limit.",
        [
            "num    whole number (double up to 2^53, or digit text)",
            "den    whole number, not negative (double or digit text)",
            "max_den whole number from 1 (double or digit text)",
        ],
        FRAC_OUT,
    ),
    "best_fraction_text": (
        ["text", "max_den"],
        "frac",
        "Find the nearest fraction of a decimal text.",
        [
            "text   char row vector",
            "max_den whole number from 1 (double or digit text)",
        ],
        FRAC_OUT,
    ),
    "nearest_fraction_of": (
        ["x", "den"],
        "parts",
        "Split a number into a whole part and a fraction of a given denominator.",
        [
            "x      real double scalar",
            "den    whole number from 1 (double or digit text)",
        ],
        "struct with the fields whole, num and den (decimal digit text)",
    ),
    "nearest_fraction_error": (
        ["x", "den"],
        "value",
        "Give the error of the nearest fraction of a given denominator.",
        [
            "x      real double scalar",
            "den    whole number from 1 (double or digit text)",
        ],
        "double",
    ),
    "parse_fraction": (
        ["text"],
        "frac",
        "Read a fraction such as 37/16 or a mixed number such as 2 5/16.",
        ["text   char row vector"],
        FRAC_OUT,
    ),
    "is_terminating_decimal": (
        ["den"],
        "value",
        "Tell if 1/den has a finite decimal form.",
        ["den    whole number, not negative (double or digit text)"],
        "logical",
    ),
    "decimal_digits_needed": (
        ["den"],
        "value",
        "Count the decimal places that the fraction needs.",
        ["den    whole number, not negative (double or digit text)"],
        "double",
    ),
    "fraction_to_decimal_text": (
        ["num", "den", "digits", "rounding"],
        "dec",
        "Write a fraction as decimal text.",
        [
            "num    whole number (double up to 2^53, or digit text)",
            "den    whole number, not negative (double or digit text)",
            "digits whole number, the decimal places",
            "rounding 0, 1, 2 or the text half-even, half-up, toward-zero",
        ],
        "struct with the fields text (char) and exact (logical)",
    ),
    "write_feet_inches": (
        ["inches", "den"],
        "text",
        "Write inches as feet, inches and a fraction such as 5' 3 7/16\".",
        [
            "inches real double scalar",
            "den    whole number from 1 (double or digit text)",
        ],
        "char row vector",
    ),
}


class Func:
    """One bound C function."""

    def __init__(
        self, name: str, kind: str, args: list[tuple[str, str]], result: str
    ) -> None:
        """Store the parts of the function."""
        self.name = name
        self.kind = kind
        self.args = args
        self.result = result


def die(message: str) -> NoReturn:
    """Stop with a message."""
    raise SystemExit(message)


def read_version() -> str:
    """Return the version of Cargo.toml."""
    match = re.search(r'^version\s*=\s*"([^"]+)"', CARGO.read_text(), re.MULTILINE)
    if match is None:
        die("gen_mex: no version in Cargo.toml")
    return match.group(1)


def split_params(text: str) -> list[tuple[str, str]]:
    """Split a C parameter list into (type, name) pairs."""
    params = []
    for part in text.split(","):
        match = re.fullmatch(r"\s*(.+?)\s*(\w+)\s*", part)
        if match is None:
            die(f"gen_mex: cannot read parameter '{part}'")
        params.append((re.sub(r"\s+", " ", match.group(1)), match.group(2)))
    return params


def classify(name: str, params: list[tuple[str, str]]) -> Func | None:
    """Return the bound function, or None when the shape is not bound."""
    types = [p[0] for p in params]
    tail_w = ["uint8_t *", "size_t", "size_t *", "RmDetail *"]
    if types[-4:] == tail_w and all(t in SCALAR for t in types[:-4]):
        args = [(SCALAR[t], n) for t, n in params[:-4]]
        return Func(name, "WRITER", args, "NONE")
    head = ["const uint8_t *", "size_t"]
    if types[:2] == head and types[-1] == "RmDetail *" and len(types) >= 4:
        out_type = types[-2].removesuffix(" *")
        middle = types[2:-2]
        if out_type in SCALAR and all(t in SCALAR for t in middle):
            args = [(SCALAR[t], n) for t, n in params[2:-2]]
            return Func(name, "PARSER", args, SCALAR[out_type])
    return None


def parse_header() -> tuple[list[Func], list[str]]:
    """Return the bound functions and the names that are left out."""
    text = HEADER.read_text()
    bound, skipped = [], []
    for match in re.finditer(r"int32_t\s+" + PREFIX + r"(\w+)\s*\(([^)]*)\)\s*;", text):
        name = match.group(1)
        # The MEX numeric ABI accepts double scalars and 128-bit integer halves.
        # C float and signed-64 ratio forms do not fit that ABI.
        if name.endswith(("_f32", "_ratio", "_i64")):
            continue
        func = classify(name, split_params(match.group(2)))
        if func is None:
            skipped.append(name)
        else:
            bound.append(func)
    return bound, skipped


def c_value(kind: str, index: int) -> str:
    """Return the C expression that reads one argument."""
    return f"mex_{kind.lower()}(&args[{index}])"


def c_wrapper(func: Func) -> str:
    """Return the C call wrapper of one function."""
    cname = PREFIX + func.name
    if func.kind == "WRITER":
        values = ", ".join(c_value(k, i) for i, (k, _) in enumerate(func.args))
        return (
            f"static int32_t mex_call_{func.name}(const MexArg *args, uint8_t *out, size_t size,\n"
            "                                    size_t *needed, RmDetail *detail)\n"
            "{\n"
            f"    return {cname}({values}, out, size, needed, detail);\n"
            "}\n"
        )
    values = "".join(", " + c_value(k, i) for i, (k, _) in enumerate(func.args))
    init = "0" if func.result in ("U16", "U32") else "{0, 0}"
    unused = "" if func.args else "    (void)args;\n"
    return (
        f"static int32_t mex_call_{func.name}(const uint8_t *input, size_t length,\n"
        "                                    const MexArg *args, MexArg *result,\n"
        "                                    RmDetail *detail)\n"
        "{\n"
        f"{unused}"
        f"    {CTYPE[func.result]} out = {init};\n"
        f"    const int32_t status = {cname}(input, length{values}, &out, detail);\n"
        f"    {STORE[func.result]}\n"
        "    return status;\n"
        "}\n"
    )


def c_entry(func: Func) -> str:
    """Return the table row of one function."""
    if len(func.args) > 2:
        die(f"gen_mex: too many arguments in {func.name}")
    types = [f"MEX_{k}" for k, _ in func.args]
    types += ["MEX_NONE"] * (2 - len(types))
    writer = f"mex_call_{func.name}" if func.kind == "WRITER" else "NULL"
    parser = f"mex_call_{func.name}" if func.kind == "PARSER" else "NULL"
    head = '    {"' + func.name + '", ' + f"{len(func.args)}U, {writer}, {parser}, "
    tail = f"MEX_{func.kind}, MEX_{func.result}, " + "{" + ", ".join(types) + "}},\n"
    return head + tail


def table_text(funcs: list[Func]) -> str:
    """Return the text of the gateway table header."""
    out = ["/* Generated by tools/matlab/gen_mex.py. Do not edit. */\n"]
    out.append(f'#define RM_MEX_VERSION "{read_version()}"\n\n')
    out.extend(c_wrapper(f) + "\n" for f in funcs)
    out.append("static const MexEntry mex_table[] = {\n")
    out.extend(c_entry(f) for f in funcs)
    out.append("};\n")
    return "".join(out)


def wrapper_text(func: Func) -> str:
    """Return the text of the MATLAB wrapper of one function."""
    names = [n for _, n in func.args]
    if func.kind == "PARSER":
        names = ["text", *names]
        result = "value"
    else:
        result = "text"
    arglist = ", ".join(names)
    lines = [
        f"function [{result}, err] = {func.name}({arglist})",
        f"%{func.name.upper()} {SUMMARY.get(func.name, func.name)}",
        f"%   {result} = ricemath.numconv.{func.name}({arglist})",
        "%",
        "%   Inputs:",
    ]
    if func.kind == "PARSER":
        lines.append("%     text   char row vector, or cell array of char row vectors")
    for kind, name in func.args:
        lines.append(f"%     {name:<6} {INPUT_DOC[kind]}")
    lines.extend(
        (
            "%   Arrays and scalars broadcast. The shape of the array input is kept.",
            "%",
            "%   Outputs:",
        )
    )
    if func.kind == "WRITER":
        lines.append(
            "%     text   char row vector (cell array of them for an array input)"
        )
    elif func.result in ("U16", "U32"):
        lines.append("%     value  double")
    else:
        lines.append(
            "%     value  decimal digit text (cell array of it for an array input)"
        )
    lines += [
        "%",
        "%     err    [] on success, or a struct (two-output form only)",
        "%",
        "%   Errors:",
        "%     One output: ricemath:numconv:<kind> with the detail text of the C library;",
        "%     kind is invalid, length, overflow, null or internal.",
        "%     Two outputs: no error is thrown for a C status; result is [] and err holds",
        "%     status, kind_name, message and the detail field (argument).",
        "%",
        f"%   {COPYRIGHT}",
        "",
        "    if nargout < 2",
        f"        {result} = ricemath_numconv_call('{func.name}', {arglist});",
        "    else",
        f"        [{result}, err] = ricemath_numconv_call('{func.name}', {arglist});",
        "    end",
        "end",
        "",
    ]
    return "\n".join(lines)


def special_text(name: str) -> str:
    """Return the text of the MATLAB wrapper of one hand-written function."""
    names, result, summary, inputs, output = SPECIAL[name]
    arglist = ", ".join(names)
    lines = [
        f"function [{result}, err] = {name}({arglist})",
        f"%{name.upper()} {summary}",
        f"%   {result} = ricemath.numconv.{name}({arglist})",
        "%",
        "%   Inputs (scalars only):",
    ]
    lines += [f"%     {line}" for line in inputs]
    lines += [
        "%",
        "%   Outputs:",
        f"%     {result:<6} {output}",
        "%     err    [] on success, or a struct (two-output form only)",
        "%",
        "%   Errors:",
        "%     One output: ricemath:numconv:<kind> with the detail text of the C library;",
        "%     kind is invalid, length, overflow, null or internal.",
        "%     Two outputs: no error is thrown for a C status; result is [] and err holds",
        "%     status, kind_name, message and the detail field (argument).",
        "%",
        f"%   {COPYRIGHT}",
        "",
        "    if nargout < 2",
        f"        {result} = ricemath_numconv_call('{name}', {arglist});",
        "    else",
        f"        [{result}, err] = ricemath_numconv_call('{name}', {arglist});",
        "    end",
        "end",
        "",
    ]
    return "\n".join(lines)


def version_text() -> str:
    """Return the text of version.m."""
    return "\n".join(
        [
            "function value = version()",
            "%VERSION Version of the C library that the gateway was generated for.",
            "%   value = ricemath.numconv.version()",
            "%",
            "%   Outputs:",
            "%     value  char row vector",
            "%",
            f"%   {COPYRIGHT}",
            "",
            "    value = ricemath_numconv_call('version');",
            "end",
            "",
        ]
    )


def generate() -> dict[str, str]:
    """Return every generated file as a path and its text."""
    funcs, skipped = parse_header()
    left = [n for n in skipped if n not in SPECIAL]
    if left:
        die(f"gen_mex: no binding for {', '.join(left)}")
    files = {"ricemath_numconv_mex_table.h": table_text(funcs)}
    files["miss_hit.cfg"] = "enable: false\n"
    files[str(PACKAGE / "version.m")] = version_text()
    for func in funcs:
        files[str(PACKAGE / f"{func.name}.m")] = wrapper_text(func)
    for name in skipped:
        files[str(PACKAGE / f"{name}.m")] = special_text(name)
    return files


def existing() -> set[str]:
    """Return the paths of the files under matlab/generated/."""
    if not OUT.is_dir():
        return set()
    return {str(p.relative_to(OUT)) for p in OUT.rglob("*") if p.is_file()}


def check() -> int:
    """Compare the generated files with the files on disk."""
    want = generate()
    bad = False
    for rel in sorted(set(want) | existing()):
        path = OUT / rel
        old = path.read_text() if path.is_file() else ""
        new = want.get(rel, "")
        if old != new:
            bad = True
            label = "stale file" if rel not in want else "changed file"
            print(f"gen_mex: {label}: matlab/generated/{rel}")
            diff = difflib.unified_diff(
                old.splitlines(), new.splitlines(), "on disk", "generated", lineterm=""
            )
            print("\n".join(diff))
    if bad:
        print("gen_mex: run python3 -I tools/matlab/gen_mex.py")
        return 1
    return 0


def write() -> int:
    """Write the generated files."""
    want = generate()
    for rel in existing() - set(want):
        (OUT / rel).unlink()
    for rel, text in want.items():
        path = OUT / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
    return 0


def main(argv: list[str]) -> int:
    """Run the command line."""
    if argv == ["--check"]:
        return check()
    if argv == ["--list"]:
        print("\n".join(f.name for f in parse_header()[0]))
        return 0
    if argv == ["--list-skipped"]:
        print("\n".join(n for n in parse_header()[1] if n not in SPECIAL))
        return 0
    if argv:
        print(__doc__)
        return 2
    return write()


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
