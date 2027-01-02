Status: draft for the owner. Not posted.

# Announcement draft for ricemath-numconv for Blood

Nothing in this file was posted, sent or submitted. No account was made, and no issue, discussion or pull request was opened. Only the owner posts.

Before a post, the owner checks:

- the repository is public;
- the tag or commit of the install line exists (replace `TAG-OR-COMMIT` with it; `git tag -l` shows only `py-v0.1.0` at the time of this draft, so no Blood tag exists yet);
- the rules of the venue were read again on the day of the post;
- the Blood version of the text is still the tested one (0.0.25, as in `blood/README.md`);
- issues are open on the repository, so the fault report place in the text is valid.

## Venues

Date of the reading of the local guide: 2027-01-01. The web pages below could not be read in this run (offline), so no rule or link is stated as a fact.

### 1. Blood project repository

- **Link:** https://github.com/anomalyco/blood (the link is given by the task; its content was not read in this run)
- **What it is:** the project page of Blood. It is the starting point for the rules of the other venues.
- **Who may post:** not read in this run
- **Posting rules:** not read in this run (rules page link: not read in this run)
- **Account needed:** not read in this run
- **Form (length, title, tags):** not read in this run
- **Date read:** not read in this run

### 2. Blood project discussions, chat or forum (links named on the project page)

- **Link:** not read in this run
- **What it is:** not read in this run
- **Who may post:** not read in this run
- **Posting rules:** not read in this run (rules page link: not read in this run)
- **Account needed:** not read in this run
- **Form (length, title, tags):** not read in this run
- **Date read:** not read in this run

### 3. Blood list of packages

- **Link:** not read in this run
- **What it is:** not read in this run
- **Who may post:** not read in this run
- **Posting rules:** not read in this run (rules page link: not read in this run)
- **Account needed:** not read in this run
- **Form (length, title, tags):** not read in this run
- **Date read:** not read in this run

### 4. General place for news of programming languages

Not added. The Blood pages were not read in this run, so no Blood page names such a place (rule of the task). Mark: not read in this run.

### Local source: `blood guide packages` (read 2027-01-01)

The guide says that Blood has no package registry, that a package is added from a Git repository with `blood pkg add`, and that `package.lock` pins the contents. It names no place for announcements, so it adds no venue.

## Texts

### Short text (280 characters at most)

ricemath-numconv for Blood turns numbers into words, Roman numerals and fractions, and back. Native Blood with no C. 30 functions, same bits as the Rust library in its tests. Tested with Blood 0.0.25; Blood is pre-alpha. MIT or Apache-2.0. Faults: use the repository's issues.

### One-paragraph text

ricemath-numconv is a native Blood package that turns whole numbers and fractions into text and reads the text back. It writes Roman numerals, English number words, ordinals and digits in bases 2 to 36. Each of its 30 ported functions gives the same bits as the Rust library in the tests of the repository. The functions that are not ported need the shared number types as a Blood package. The package has `caps: []` and no C code. It is tested with Blood 0.0.25 only. Blood is pre-alpha, and this package is young. The licence is MIT or Apache-2.0. To add it, run `blood pkg add https://github.com/ricemath/ricemath-numconv.git --rev=TAG-OR-COMMIT --path=blood/numconv`. To report a fault, use the issues of the repository.

### Long text

Title: ricemath-numconv: number words, Roman numerals and fractions for Blood

ricemath-numconv is a library for Blood, a programming language that is in pre-alpha. It turns whole numbers and fractions into text, and it reads the text back. It writes Roman numerals, English number words and ordinals. It writes digits in bases from 2 to 36, in balanced ternary and in negative bases. It reads decimals, fractions and Roman numerals.

The package is a native Blood package. Its manifest sets caps to an empty list, so it asks the host for no access. It has no C code and calls no Rust library.

Each of the 30 ported functions gives the same bits as the Rust library of the same project. The repository runs the Blood functions and the Rust functions on the same inputs, and it compares the results.

Some functions are not ported. The forms that need the shared number types as a Blood package are not in this package. They are the ratio forms, the 64-bit integer forms, the measured-number forms and the propagate forms.

The package is tested with Blood 0.0.25 only. Blood itself is pre-alpha and changes often. This package is young, so expect changes.

The licence is MIT or Apache-2.0. You may use either one.

To add the package, run this line in your application folder:

blood pkg add https://github.com/ricemath/ricemath-numconv.git --rev=TAG-OR-COMMIT --path=blood/numconv

The README in blood/ has the full install notes and an example. To report a fault, open an issue in the repository of the package.

## Proof of each statement and number

| Statement or number in the texts | File that proves it |
|---|---|
| Blood version 0.0.25 is the tested one | `blood/README.md` (line "This package is tested with Blood 0.0.25 only."); `tools/blood/verify.mjs` (line 129) |
| Blood is pre-alpha; the package is not for production | `blood/README.md` (line "Blood itself is pre-alpha ...") |
| Native package with `caps: []` and no C code | `blood/numconv/package.blood` (line 1, `caps: []`); `blood/README.md` ("The package is written in Blood. It calls no C or Rust library.") |
| Same bits as the Rust library, checked by replay | `examples/blood_table.rs` (prints the Rust calls); `tools/blood/verify.mjs` (function `runReplay`, which reads `target/blood/table.tsv`) |
| 30 ported functions | `blood/README.md` (30 `###` function sections, counted in this run); `blood/PERFORMANCE.md` (30 benchmarks) |
| Functions not ported and the reason | `blood/README.md` (line starting `Not in this language:`) |
| Licence MIT or Apache-2.0 | `blood/README.md` (footer); `LICENSE-MIT`; `LICENSE-APACHE` |
| The install line | `blood/README.md` (the `blood pkg add` line; the text replaces its `FULL_COMMIT` with `TAG-OR-COMMIT`) |
| Package is young | `blood/README.md` (Release notes: 0.1.0) |
| Fault report in the repository | Owner check (see the list above): issues must be open on the repository |
| No speed number is stated | `blood/PERFORMANCE.md` holds the only speed numbers; none is used in the texts |
| No tag or release is named | `git tag -l` shows only `py-v0.1.0`; the texts name none and use `TAG-OR-COMMIT` |
