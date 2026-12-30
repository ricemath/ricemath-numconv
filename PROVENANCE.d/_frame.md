# Provenance

The code is written new from the mathematics. No upstream code is ported.

## Methods

The rules of standard Roman numerals and of English number names as commonly known (`read: none`). No upstream code is read.

`read: none` means that no text of the source was read for the seed.

## Not permitted

`num2words` (LGPL-2.1) and Perl modules under the Perl licence: do not read, run or copy them. `inflect` and `n2words`: their licence files are not checked, so do not read them.

## Tools

| Tool | Licence | Use |
|---|---|---|
| Python standard library | PSF-2.0 | the fixture generator and the gate checks |
| https://raw.githubusercontent.com/ricemath/ricemath-roots/15fc77b485c44db343662499f8178473234f911f/docs/ci-template.md | 2026-12-23 | fd27fba2d1f377fa133f9e04ce338f3efc3375f7e29fa2ee2d6e354e838ae625 | docs/sources/ci-template/ci-template.md |
<!-- parts -->

## Excel C API reference

Microsoft Excel C API reference (public documentation on Microsoft Learn): used for interoperability facts only (XLOPER12 type layout, xltype* and xlf*/xlc* constants, Excel12/Excel12v and xlAutoOpen/xlAutoClose/xlAutoFree12 signatures, calling convention). No documentation text, SDK header (xlcall.h) or sample code is copied; the Excel XLL SDK files are not used. Owner-approved 2026-12-04.
