# Language coverage exceptions

`tools/check_language_functions.py` compares each function of `capi/include/` with the source of each language folder. A function that a folder does not have must be in this table with a real reason. "Not written yet" is not a reason. An entry that is not necessary fails the check. R and Excel have no 32-bit number type: one line with the function `*_f32` covers them.

The base functions have full coverage. The numeric forms below use C types
that these bindings do not carry. Their existing calls use the plain functions.

| language | function | reason |
|---|---|---|
| ada | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| ada | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| ada | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| cobol | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| cobol | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| cobol | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| csharp | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| csharp | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| csharp | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| excel | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| excel | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| excel | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| excel-xll | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| excel-xll | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| excel-xll | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| fortran | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| fortran | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| fortran | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| go | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| go | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| go | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| java | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| java | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| java | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| matlab | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| matlab | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| matlab | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| perl | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| perl | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| perl | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| python | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| python | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| python | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| r | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| r | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| r | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
| wasm | `*_f32` | The numeric binding uses double inputs and results; it has no float ABI. |
| wasm | `*_ratio` | The numeric binding uses separate 128-bit fraction fields; it has no signed-64 ratio ABI. |
| wasm | `*_i64` | The real-number binding uses double inputs; it has no checked signed-64 real input ABI. |
