"""Register of sources and methods of every public function (standard library only).

  python3 -I tools/bibliography.py --write   make the generated files
  python3 -I tools/bibliography.py --check   fail when a rule or a generated file is wrong
Add --root DIR to work on another tree (the tests do this). See docs/bibliography/README.md.
"""

from __future__ import annotations

import re
import sys
import tomllib
from pathlib import Path

WORK_KINDS = {"paper", "book", "standard", "report", "dataset", "web", "code"}
FN_KINDS = {"published", "textbook", "derived", "definition", "algorithm", "constants", "same-as"}
READS = {"direct": 2, "via": 1, "none": 0}
ROLES = {"formula", "algorithm", "constants", "range", "see-also"}
READ_WORDS = {"direct": "read directly", "via": "read through another work", "none": "not read"}
BIB_TYPES = {"paper": "article", "book": "book", "report": "techreport"}
PUB_FN = re.compile(r"^pub fn (\w+)")


class Tree:
    """The files of one repository tree."""

    def __init__(self, root: Path) -> None:
        """Set up the object."""
        self.root = root
        self.errors: list[str] = []

    def path(self, rel: str) -> Path:
        """Do the step named path."""
        return self.root / rel

    def text(self, rel: str) -> str | None:
        """Do the step named text."""
        p = self.path(rel)
        return p.read_text(encoding="utf-8") if p.is_file() else None

    def toml(self, rel: str) -> dict:
        """Do the step named toml."""
        text = self.text(rel)
        return tomllib.loads(text) if text is not None else {}

    def lines(self, rel: str) -> list[str]:
        """Do the step named lines."""
        text = self.text(rel) or ""
        return [
            x.split("\t")[0].strip()
            for x in text.splitlines()
            if x.strip() and not x.startswith("#")
        ]

    def fail(self, name: str, what: str) -> None:
        """Do the step named fail."""
        self.errors.append(f"{name}: {what}")


def public_functions(tree: Tree) -> dict[str, tuple[str, int]]:
    """Return name -> (file, line index) of each top level `pub fn` in src/."""
    found: dict[str, tuple[str, int]] = {}
    for file in sorted(tree.path("src").rglob("*.rs")):
        rel = file.relative_to(tree.root).as_posix()
        for index, line in enumerate(file.read_text(encoding="utf-8").splitlines()):
            match = PUB_FN.match(line)
            if match:
                found[match.group(1)] = (rel, index)
    return found


def headings(tree: Tree, rel: str) -> dict[str, str]:
    """Return heading -> body of each `## ` section of a methods file."""
    text = tree.text(rel)
    result: dict[str, str] = {}
    if text is None:
        return result
    for part in re.split(r"^## ", text, flags=re.MULTILINE)[1:]:
        title, _, body = part.partition("\n")
        result[title.strip()] = body
    return result


def work_title(works: dict, key: str | None) -> str:
    """Do the step named work title."""
    return str(works.get(key or "", {}).get("title", key))


def ref_words(works: dict, ref: dict) -> str:
    """Do the step named ref words."""
    title = work_title(works, ref.get("work", ""))
    locator = ref.get("locator", "missing")
    return f"{title} (locator: {locator}; {READ_WORDS.get(str(ref.get('read')), '?')})"


class Register:
    """The register with its completeness rule."""

    def __init__(self, tree: Tree) -> None:
        """Set up the object."""
        self.tree = tree
        self.works = tree.toml("docs/bibliography/works.toml")
        self.funcs = tree.toml("docs/bibliography/functions.toml")
        self.public = public_functions(tree)
        self.gaps = {
            x.split("\t")[0]: x.partition("\t")[2].strip()
            for x in (tree.text("docs/missing-citations.txt") or "").splitlines()
            if x.strip() and not x.startswith("#")
        }
        self.first = set(tree.lines("docs/bibliography/first-gaps.txt"))
        self.memo: dict[str, bool] = {}

    def section(self, name: str) -> str | None:
        """Do the step named section."""
        method = self.funcs[name].get("method", "")
        file, _, heading = method.partition("#")
        return headings(self.tree, file).get(heading)

    def complete(self, name: str, seen: tuple[str, ...] = ()) -> bool:
        """Do the step named complete."""
        if name in self.memo:
            return self.memo[name]
        entry = self.funcs.get(name)
        if entry is None or name in seen:
            return False
        kind = entry.get("kind")
        trail = (*seen, name)
        if kind == "same-as":
            result = self.complete(str(entry.get("of", "")), trail)
        elif kind in ("definition", "derived"):
            body = self.section(name)
            word = "Definition:" if kind == "definition" else "Derivation:"
            result = body is not None and word in body
        else:
            result = any(
                r.get("read") in ("direct", "via") and r.get("locator") not in (None, "", "missing")
                for r in entry.get("refs", [])
            )
        result = result and all(self.complete(u, trail) for u in entry.get("uses", []))
        self.memo[name] = result
        return result

    def register_read(self, key: str) -> int:
        """Do the step named register read."""
        ranks = [
            READS.get(r.get("read"), 0)
            for e in self.funcs.values()
            for r in e.get("refs", [])
            if r.get("work") == key
        ]
        return max(ranks, default=0)


def check_works(reg: Register) -> None:
    """Check the form of each work."""
    for key, work in reg.works.items():
        if work.get("kind") not in WORK_KINDS:
            reg.tree.fail(key, "work kind must be one of " + ", ".join(sorted(WORK_KINDS)))
        for need in ("authors", "title", "year", "checked"):
            if need not in work:
                reg.tree.fail(key, f"work needs the key {need}")


def check_ref(reg: Register, name: str, ref: dict) -> None:
    """Check one ref of a function."""
    work = ref.get("work")
    read = ref.get("read")
    if work not in reg.works:
        reg.tree.fail(name, f"ref names no work: {work}; add [{work}] to works.toml")
    if read not in READS:
        reg.tree.fail(name, "ref read must be direct, via or none")
    if ref.get("role") not in ROLES:
        reg.tree.fail(name, "ref role must be one of " + ", ".join(sorted(ROLES)))
    if read == "via" and ref.get("via") not in reg.works:
        reg.tree.fail(name, f"read via needs `via` = the key of a work; got {ref.get('via')}")
    if read in ("direct", "via") and ref.get("locator") in (None, "", "missing"):
        reg.tree.fail(name, f"a {read} ref to {work} needs a locator (page, section or equation)")


def check_entry(reg: Register, name: str, entry: dict) -> None:
    """Check one entry of functions.toml."""
    kind = entry.get("kind")
    if name not in reg.public:
        reg.tree.fail(name, "name does not exist in src/; remove the entry")
    if kind not in FN_KINDS:
        reg.tree.fail(name, "kind must be one of " + ", ".join(sorted(FN_KINDS)))
    if kind == "same-as":
        if entry.get("of") not in reg.funcs or entry.get("refs"):
            reg.tree.fail(name, "same-as needs `of` = an entry and no refs")
    elif reg.section(name) is None:
        file, _, heading = str(entry.get("method", "")).partition("#")
        where = file or "docs/methods/<module>.md"
        reg.tree.fail(name, f"method heading is missing; write `## {heading or name}` in {where}")
    for ref in entry.get("refs", []):
        check_ref(reg, name, ref)
    done = reg.complete(name)
    if done and name in reg.gaps:
        reg.tree.fail(name, "function is complete; remove it from docs/missing-citations.txt")
    if not done and name not in reg.gaps:
        reg.tree.fail(
            name, "function is not complete; add `name<TAB>reason` to missing-citations.txt"
        )


def check_rules(reg: Register) -> None:
    """Check every rule of the register."""
    check_works(reg)
    for name in reg.public:
        if name not in reg.funcs and name not in reg.gaps:
            reg.tree.fail(
                name,
                f'public function has no entry; add ["{name}"] to functions.toml and a section '
                "to docs/methods, or list it in docs/missing-citations.txt",
            )
    for name, entry in reg.funcs.items():
        check_entry(reg, name, entry)
    for name in reg.gaps:
        if name not in reg.public:
            reg.tree.fail(name, "gap name does not exist in src/; remove the line")
        if name not in reg.first:
            reg.tree.fail(
                name, "gap name is not in docs/bibliography/first-gaps.txt; it only gets shorter"
            )
    check_specs(reg)


def check_specs(reg: Register) -> None:
    """Fail when a spec citation with `work:` says more than the register."""
    for spec in (
        sorted(reg.tree.path("spec").glob("*.yaml")) if reg.tree.path("spec").is_dir() else []
    ):
        work = None
        for line in spec.read_text(encoding="utf-8").splitlines():
            if re.match(r"^  - source:", line):
                work = None
            found = re.match(r"^    work:\s*(\S+)", line)
            if found:
                work = found.group(1).strip('"')
                if work not in reg.works:
                    reg.tree.fail(spec.name, f"citation names no work: {work}")
            claim = re.match(r"^    read:\s*(\w+)", line)
            if (
                claim
                and work in reg.works
                and READS.get(claim.group(1), 0) > reg.register_read(work or "")
            ):
                reg.tree.fail(
                    spec.name,
                    f"citation of {work} says read: {claim.group(1)}, the register says less",
                )


def status_words(reg: Register, name: str) -> str:
    """Do the step named status words."""
    if name in reg.funcs and reg.complete(name):
        return "complete"
    return "gap: " + reg.gaps.get(name, "not complete")


def refs_block(reg: Register, name: str) -> list[str]:
    """Do the step named refs block."""
    entry = reg.funcs[name]
    out = [
        "///",
        "/// # References",
        "///",
        f"/// - Method: `{entry.get('method', '')}`",
        "/// - Status: " + re.sub(r"\b([a-z]+(?:_[a-z]+)+)\b", r"`\1`", status_words(reg, name)),
    ]
    if entry.get("kind") == "same-as":
        out.append(f"/// - Same as `{entry.get('of')}`.")
    out.extend(
        f"/// - Source: {ref_words(reg.works, ref)}, role {ref.get('role')}."
        for ref in entry.get("refs", [])
    )
    return out


def rewrite_rust(reg: Register, rel: str, text: str) -> str:
    """Do the step named rewrite rust."""
    lines = text.split("\n")
    for name in reg.funcs:
        if name not in reg.public or reg.public[name][0] != rel:
            continue
        at = next(
            i
            for i, x in enumerate(lines)
            if x.startswith(f"pub fn {name}")
            and not x[len(f"pub fn {name}") :][:1].isalnum()
            and x[len(f"pub fn {name}") :][:1] != "_"
        )
        end = at
        while end > 0 and lines[end - 1].lstrip().startswith("#["):
            end -= 1
        start = end
        while start > 0 and lines[start - 1].lstrip().startswith("///"):
            start -= 1
        block = lines[start:end]
        cut = next((i for i, x in enumerate(block) if x.strip() == "/// # References"), len(block))
        block = block[:cut]
        while block and block[-1].strip() == "///":
            block.pop()
        lines[start:end] = block + refs_block(reg, name)
    return "\n".join(lines)


def bib_text(reg: Register) -> str:
    """Do the step named bib text."""
    out = []
    for key, w in sorted(reg.works.items()):
        fields = [
            ("author", " and ".join(w.get("authors", []))),
            ("title", w.get("title", "")),
            ("year", w.get("year", "")),
        ]
        for src, dst in (
            ("container", "journal"),
            ("volume", "volume"),
            ("issue", "number"),
            ("pages", "pages"),
            ("publisher", "publisher"),
            ("edition", "edition"),
            ("doi", "doi"),
            ("url", "url"),
        ):
            if src in w:
                fields.append((dst, w[src]))
        body = ",\n".join(f"  {k} = {{{v}}}" for k, v in fields)
        out.append(f"@{BIB_TYPES.get(w.get('kind'), 'misc')}{{{key},\n{body}\n}}\n")
    return "\n".join(out)


def counts(reg: Register) -> tuple[int, int]:
    """Do the step named counts."""
    return sum(1 for n in reg.public if n in reg.funcs and reg.complete(n)), len(reg.public)


def page_text(reg: Register) -> str:
    """Do the step named page text."""
    done, total = counts(reg)
    out = [
        "# Bibliography",
        "",
        (
            f"{done} of {total} public functions are complete. The gaps are in "
            "`docs/missing-citations.txt`. A work that nobody read says so below."
        ),
        "",
    ]
    for key, w in sorted(reg.works.items()):
        out += [
            f"## {w.get('title')} (`{key}`)",
            "",
            (
                f"- Kind: {w.get('kind')}. Authors: {', '.join(w.get('authors', []))}. "
                f"Year: {w.get('year')}."
            ),
        ]
        if "url" in w:
            out.append(f"- Address: {w['url']}")
        out.append(f"- Checked: {w.get('checked')}")
        for name, entry in reg.funcs.items():
            for ref in entry.get("refs", []):
                if ref.get("work") == key:
                    words = READ_WORDS.get(str(ref.get("read")), "?")
                    out.append(
                        f"- Used by `{name}`: role {ref.get('role')}, "
                        f"locator {ref.get('locator')}, {words}."
                    )
        out.append("")
    return "\n".join(out)


def rewrite_functions_page(reg: Register, text: str) -> str:
    """Do the step named rewrite functions page."""
    lines = text.split("\n")
    for name in reg.funcs:
        try:
            at = lines.index(f"### {name}")
        except ValueError:
            continue
        end = at + 1
        while end < len(lines) and not lines[end].startswith("#"):
            end += 1
        body = [x for x in lines[at + 1 : end] if not x.startswith("**Sources:**")]
        while body and not body[-1].strip():
            body.pop()
        works = ", ".join(
            work_title(reg.works, r.get("work")) + f" ({READ_WORDS.get(r.get('read'), '?')})"
            for r in reg.funcs[name].get("refs", [])
        )
        line = (
            f"**Sources:** method in `{reg.funcs[name].get('method')}`; "
            f"status: {status_words(reg, name)}." + (f" Works: {works}." if works else "")
        )
        lines[at + 1 : end] = [*body, "", line, ""]
    return "\n".join(lines)


def rewrite_readme(reg: Register, text: str) -> str:
    """Do the step named rewrite readme."""
    done, total = counts(reg)
    line = (
        f"Sources and methods: {done} of {total} public functions have a complete source or "
        "method; see [the bibliography](docs/pages/bibliography.md) and "
        "[the gaps](docs/missing-citations.txt)."
    )
    lines = text.split("\n")
    while any(x.startswith("Sources and methods:") for x in lines):
        at = next(i for i, x in enumerate(lines) if x.startswith("Sources and methods:"))
        del lines[at : at + (2 if lines[at + 1 : at + 2] == [""] else 1)]
    if "## Licence" in lines:
        at = lines.index("## Licence")
        lines[at:at] = [line, ""]
    else:
        lines += ["", line, ""]
    return "\n".join(lines)


def outputs(reg: Register) -> dict[str, str]:
    """Do the step named outputs."""
    tree = reg.tree
    result = {
        "docs/bibliography/works.bib": bib_text(reg),
        "docs/pages/bibliography.md": page_text(reg),
    }
    for rel in sorted({v[0] for v in reg.public.values()}):
        result[rel] = rewrite_rust(reg, rel, tree.text(rel) or "")
    for rel, func in (
        ("docs/pages/functions.md", rewrite_functions_page),
        ("README.md", rewrite_readme),
    ):
        text = tree.text(rel)
        if text is not None:
            result[rel] = func(reg, text)
    return result


def main(argv: list[str]) -> int:
    """Do the step named main."""
    root = (
        Path(argv[argv.index("--root") + 1])
        if "--root" in argv
        else Path(__file__).resolve().parent.parent
    )
    tree = Tree(root)
    reg = Register(tree)
    if "--write" in argv:
        for rel, text in outputs(reg).items():
            tree.path(rel).parent.mkdir(parents=True, exist_ok=True)
            tree.path(rel).write_text(text, encoding="utf-8")
        return 0
    if "--check" not in argv:
        print(__doc__)
        return 2
    check_rules(reg)
    for rel, text in outputs(reg).items():
        if tree.text(rel) != text:
            tree.fail(
                rel,
                "differs from what --write gives; run: python3 -I tools/bibliography.py --write",
            )
    for line in tree.errors:
        print("bibliography:", line)
    if tree.errors:
        return 1
    done, total = counts(reg)
    print(f"bibliography: ok, {done} of {total} public functions complete")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
