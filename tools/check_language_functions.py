#!/usr/bin/env python3
"""Check that each language folder has each function of the C header.

Standard library only. Run: python3 -I tools/check_language_functions.py [--self-test]
Exit 0 when every function of capi/include/ is present (or listed with a real reason in
docs/language-coverage.md) in the source of every language folder.
"""
import os
import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HEADER_DIR = "capi/include"
TABLE = "docs/language-coverage.md"
LANGUAGES = ["go", "python", "wasm", "r", "perl", "java", "csharp", "ada",
             "fortran", "matlab", "excel", "excel-xll", "cobol"]

# ---- The one table of naming rules --------------------------------------------------
RULES = {
    # prefixes of the header and of the language wrappers; removed from each name
    "prefixes": ["rmnumconv", "ricemathnumconv", "numconv"],
    # endings that a language may add or drop (compared after case and "_" are removed)
    "endings": ["f32", "u", "propagate", "with", "batch", "detail"],
    # functions that a user does not call
    "internal": ["rm_numconv_status_text", "rm_numconv_error_kind",
                 "rm_numconv_work_length", "rm_numconv_struct_size"],
    # source file extensions that count; README and other documents do not
    "source_ext": {".go", ".py", ".js", ".mjs", ".ts", ".rs", ".r", ".R", ".pm", ".pl",
                   ".java", ".cs", ".ads", ".adb", ".f90", ".m", ".c", ".h", ".cob",
                   ".cbl", ".cpy", ".html"},
    # folders that are not library source
    "skip_dirs": {"tests", "test", "t", "examples", "node_modules", "target", "tools",
                  "package-test", ".git", "man", "docs"},
    # only cobol: a program calls the C function and the page documents the call
    "readme_counts": {"cobol"},
}
BAD_REASONS = re.compile(r"^\s*(not\s+(written|done|added|implemented)\s*(yet)?|todo|tbd|"
                         r"later|missing|n/?a|none|-*)\s*\.?\s*$", re.IGNORECASE)


def squash(text):
    return re.sub(r"[^a-z0-9]", "", text.lower())


def header_functions(root):
    names = []
    d = os.path.join(root, HEADER_DIR)
    for fn in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if fn.endswith(".h"):
            with open(os.path.join(d, fn), encoding="utf-8") as f:
                names += re.findall(r"\b(rm_numconv_[a-z0-9_]+)\s*\(", f.read())
    names = sorted(set(names) - set(RULES["internal"]))
    if not names:
        raise SystemExit("error: no function name found in " + HEADER_DIR)
    return names


def source_files(root, lang):
    base = os.path.join(root, lang)
    for dp, dns, fns in os.walk(base):
        dns[:] = [d for d in dns if d not in RULES["skip_dirs"] or
                  (lang == "cobol" and d in ("tests", "examples"))]
        for fn in fns:
            ext = os.path.splitext(fn)[1]
            ok = ext in RULES["source_ext"] or (lang in RULES["readme_counts"] and ext == ".md")
            if ok:
                yield os.path.join(dp, fn)


def short(name):
    return squash(name[len("rm_numconv_"):])


def idents(text):
    out = set()
    for tok in re.findall(r"[A-Za-z_][A-Za-z0-9_]*", text):
        s = squash(tok)
        forms = {s}
        for p in RULES["prefixes"]:
            if s.startswith(p):
                forms.add(s[len(p):])
        for f in tuple(forms):
            for e in RULES["endings"]:
                if f.endswith(e):
                    forms.add(f[: -len(e)])
        out |= forms
    return out


def present(root, lang, names):
    found = set()
    for path in source_files(root, lang):
        with open(path, encoding="utf-8", errors="replace") as f:
            ids = idents(f.read())
        found |= {n for n in names if short(n) in ids}
    return found


def read_exceptions(root):
    rows, errors = [], []
    p = os.path.join(root, TABLE)
    if not os.path.isfile(p):
        return rows, ["missing " + TABLE]
    with open(p, encoding="utf-8") as f:
        for n, line in enumerate(f, 1):
            if not line.startswith("|"):
                continue
            cells = [c.strip().strip("`") for c in line.strip().strip("|").split("|")]
            if len(cells) < 3 or cells[0].lower() == "language" or set(cells[0]) <= set("-: "):
                continue
            rows.append((n, cells[0], cells[1], "|".join(cells[2:])))
    return rows, errors


def find_exception(rows, lang, name):
    for i, (_, row_lang, fn, _r) in enumerate(rows):
        if row_lang != lang:
            continue
        if fn in (name, name[len("rm_numconv_"):]) or (fn.startswith("*_") and name.endswith(fn[1:])):
            return i
    return None


def check_table_rows(rows, languages, used):
    errors = []
    for i, (n, lang, fn, reason) in enumerate(rows):
        if lang not in languages:
            continue
        if BAD_REASONS.match(reason):
            errors.append(f"{TABLE}:{n}: {lang} {fn}: reason '{reason}' is not a reason")
        if i not in used:
            errors.append(f"{TABLE}:{n}: {lang} {fn}: exception is not necessary")
    return errors


def check(root, languages, check_table=True):
    names = header_functions(root)
    rows, errors = read_exceptions(root)
    used = set()
    lines = []
    for lang in languages:
        found = present(root, lang, names)
        missing = []
        for n in names:
            if n in found:
                continue
            hit = find_exception(rows, lang, n)
            if hit is None:
                missing.append(n)
            else:
                used.add(hit)
        lines.append(f"{lang}: {len(names) - len(missing)} of {len(names)} functions")
        errors += [f"{lang}: function {n} is absent" for n in missing]
    if check_table:
        errors += check_table_rows(rows, languages, used)
    return lines, errors


def self_test():
    names = header_functions(ROOT)
    target = "rm_numconv_write_roman"
    if target not in names:
        target = names[0]
    for lang in ("go", "python"):
        tmp = tempfile.mkdtemp(prefix="langcheck")
        try:
            for sub in (HEADER_DIR, lang):
                shutil.copytree(os.path.join(ROOT, sub), os.path.join(tmp, sub))
            Path(tmp, "docs").mkdir(parents=True)
            Path(tmp, TABLE).write_text("| language | function | reason |\n|---|---|---|\n", encoding="utf-8")
            for path in source_files(tmp, lang):
                text = Path(path).read_text(encoding="utf-8", errors="replace")
                new = re.sub(r"[A-Za-z_][A-Za-z0-9_]*",
                             lambda m: "removed_x" if short(target) in idents(m.group(0)) else m.group(0), text)
                if new != text:
                    Path(path).write_text(new, encoding="utf-8")
            _, errs = check(tmp, [lang], check_table=False)
            want = f"{lang}: function {target} is absent"
            if errs != [want]:
                print(f"self-test FAILED for {lang}: expected {want!r}, got {errs!r}")
                return 1
        finally:
            shutil.rmtree(tmp, ignore_errors=True)
    print("self-test ok: a removed function is named")
    return 0


def main(argv):
    if "--self-test" in argv:
        return self_test()
    lines, errors = check(ROOT, LANGUAGES)
    print("\n".join(lines))
    for e in errors:
        print("error: " + e)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
