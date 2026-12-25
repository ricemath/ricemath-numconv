# Language coverage exceptions

`tools/check_language_functions.py` compares each function of `capi/include/` with the source of each language folder. A function that a folder does not have must be in this table with a real reason. "Not written yet" is not a reason. An entry that is not necessary fails the check. R and Excel have no 32-bit number type: one line with the function `*_f32` covers them.

Today every language folder has every function, so the table has no entry.

| language | function | other name or reason |
|---|---|---|
