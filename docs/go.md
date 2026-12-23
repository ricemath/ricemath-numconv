# Go library

**Languages:** [C](c-api.md) | Go

This library turns whole numbers into text and text back into whole numbers. It writes Roman numerals, English number names, and digits in many bases. The Go package `numconv` is a pure Go port of every function of the Rust crate.

## Status

| Part | Content | State |
| --- | --- | --- |
| 1 | Package, errors, bounds, fixture reader | done |
| 2 | Replay helper and the 12 functions | done |
| 3 | This document, the example and the README line | done |
| 4 | cgo package | done |

## Install

- Module path: `github.com/ricemath/ricemath-numconv/go`. Package: `numconv`.
- Go 1.24 or newer. The package uses the standard library only.
- The package is not published. Use it from a clone. Add a `replace` line to your `go.mod`:

```text
require github.com/ricemath/ricemath-numconv/go v0.0.0
replace github.com/ricemath/ricemath-numconv/go => ../ricemath-numconv/go
```

## Quick start

This code reads English number words. It shows the success path:

```go
value, err := numconv.ParseCardinal("minus one hundred twenty-one")
if err != nil {
	fmt.Println("error:", err)
	return
}
fmt.Printf("value = %s\n", value.String())
```

This code shows the error path. `ParseRoman` refuses `IIII`:

```go
_, err := numconv.ParseRoman("IIII")
var bad *numconv.InvalidInputError
fmt.Printf("is invalid input: %t\n", errors.Is(err, numconv.ErrInvalidInput))
if errors.As(err, &bad) {
	fmt.Printf("name = %s\n", bad.Name)
	fmt.Printf("text = %s\n", err.Error())
}
```

## Functions

| Rust function | Go function | Go signature |
| --- | --- | --- |
| `parse_cardinal` | `ParseCardinal` | `(text string) (*big.Int, error)` |
| `write_radix` | `WriteRadix` | `(value *big.Int, base uint32, out []byte) (string, error)` |
| `parse_radix` | `ParseRadix` | `(text string, base uint32) (*big.Int, error)` |
| `write_negative_radix` | `WriteNegativeRadix` | `(value *big.Int, base uint32, out []byte) (string, error)` |
| `parse_negative_radix` | `ParseNegativeRadix` | `(text string, base uint32) (*big.Int, error)` |
| `write_balanced_ternary` | `WriteBalancedTernary` | `(value *big.Int, out []byte) (string, error)` |
| `parse_balanced_ternary` | `ParseBalancedTernary` | `(text string) (*big.Int, error)` |
| `write_roman` | `WriteRoman` | `(value uint16, out io.Writer) error` |
| `parse_roman` | `ParseRoman` | `(text string) (uint16, error)` |
| `write_cardinal` | `WriteCardinal` | `(value *big.Int, out []byte) (string, error)` |
| `write_ordinal` | `WriteOrdinal` | `(value *big.Int, out []byte) (string, error)` |
| `write_ordinal_number` | `WriteOrdinalNumber` | `(value *big.Int, out []byte) (string, error)` |

Rust `i128` and `u128` become `*big.Int`. The Go code checks the range. Rust `Error` becomes the types in [Errors](#errors). No value has a unit: all values are pure numbers.

Each writer that takes `out []byte` returns text that is the start of `out`. If `out` is too short, the writer gives a `*LengthError` and `out` stays unchanged.

### `ParseCardinal`

**In plain words:** Reads English number words and gives the number.

**Call:** `numconv.ParseCardinal(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | English number words, for example `minus one hundred twenty-one` | The exact form that `WriteCardinal` writes; the value must fit in 128 signed bits |

**Result:** a `*big.Int`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `text` | The text is not in the standard form | Use lowercase words, single spaces, no `and` |
| `*OverflowError` | The value does not fit in 128 signed bits | Use a smaller number |

**Example:**

```go
value, _ := numconv.ParseCardinal("minus one hundred twenty-one")
fmt.Println(value)
```

Printed output: `-121`

**Method:** The sum of group × 1000^k, with the sign of the prefix. Each step is range checked.

### `WriteRadix`

**In plain words:** Writes a number in digits of a base from 2 to 36.

**Call:** `numconv.WriteRadix(value, base, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The number | 128 signed bits |
| `base` | `uint32` | none | The base | 2 to 36 |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the text, in lower case.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `base` | The base is not from 2 to 36 | Use a base from 2 to 36 |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteRadix(big.NewInt(255), 16, make([]byte, 200))
fmt.Println(text)
```

Printed output: `ff`

**Method:** Repeated division by the base.

### `ParseRadix`

**In plain words:** Reads digits of a base from 2 to 36 and gives the number.

**Call:** `numconv.ParseRadix(text, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | Digits, in either case, with an optional sign | Digits below the base |
| `base` | `uint32` | none | The base | 2 to 36 |

**Result:** a `*big.Int`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `base` or `text` | Bad base, or a digit that the base does not permit | Check the base and the digits |
| `*OverflowError` | The value does not fit in 128 signed bits | Use fewer digits |

**Example:**

```go
value, _ := numconv.ParseRadix("ff", 16)
fmt.Println(value)
```

Printed output: `255`

**Method:** Horner steps with a range check on each step.

### `WriteNegativeRadix`

**In plain words:** Writes a number in a negative base, for example base -2.

**Call:** `numconv.WriteNegativeRadix(value, base, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The number | 128 signed bits |
| `base` | `uint32` | none | The size of the negative base: 2 means base -2 | 2 to 36 |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the text, in lower case.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `base` | The base is not from 2 to 36 | Use a base from 2 to 36 |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteNegativeRadix(big.NewInt(-2), 2, make([]byte, 200))
fmt.Println(text)
```

Printed output: `10`

**Method:** Repeated division by the negative base, with a non-negative remainder.

### `ParseNegativeRadix`

**In plain words:** Reads digits of a negative base and gives the number.

**Call:** `numconv.ParseNegativeRadix(text, base)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | Digits | Digits below the base |
| `base` | `uint32` | none | The size of the negative base | 2 to 36 |

**Result:** a `*big.Int`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `base` or `text` | Bad base or bad digit | Check the base and the digits |
| `*OverflowError` | The value does not fit in 128 signed bits | Use fewer digits |

**Example:**

```go
value, _ := numconv.ParseNegativeRadix("110", 2)
fmt.Println(value)
```

Printed output: `2`

**Method:** Horner steps with the negative base and a range check on each step.

### `WriteBalancedTernary`

**In plain words:** Writes a number in balanced ternary with the digits `-`, `0` and `+`.

**Call:** `numconv.WriteBalancedTernary(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The number | 128 signed bits |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the text.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteBalancedTernary(big.NewInt(5), make([]byte, 200))
fmt.Println(text)
```

Printed output: `+--`

**Method:** Repeated Euclidean division by 3. A remainder of 2 gives `-` and carries 1.

### `ParseBalancedTernary`

**In plain words:** Reads balanced ternary text and gives the number.

**Call:** `numconv.ParseBalancedTernary(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | Digits `-`, `0` and `+` | Only these digits |

**Result:** a `*big.Int`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `text` | A digit is not `-`, `0` or `+` | Use only these digits |
| `*OverflowError` | The value does not fit in 128 signed bits | Use fewer digits |

**Example:**

```go
value, _ := numconv.ParseBalancedTernary("+--")
fmt.Println(value)
```

Printed output: `5`

**Method:** Horner steps with base 3 and a range check on each step.

### `WriteRoman`

**In plain words:** Writes a year or a number as a Roman numeral.

**Call:** `numconv.WriteRoman(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `uint16` | none | The number | 1 to 3999 |
| `out` | `io.Writer` | none | Where the text goes | Must not fail |

**Result:** none. The text goes to `out`, in upper case.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `value` | The value is 0 or above 3999 | Use 1 to 3999 |
| `*WriteError` | The writer reported an error | Check the writer |

**Example:**

```go
_ = numconv.WriteRoman(1994, os.Stdout)
```

Printed output: `MCMXCIV`

**Method:** The greedy method with a fixed table of parts.

### `ParseRoman`

**In plain words:** Reads a Roman numeral and gives the number.

**Call:** `numconv.ParseRoman(text)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `text` | `string` | none | A Roman numeral in upper case | Standard form, `I` to `MMMCMXCIX` |

**Result:** a `uint16`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `text` | The text is not standard, for example `IIII` or `IC` | Use the standard form |

**Example:**

```go
value, _ := numconv.ParseRoman("MCMXCIV")
fmt.Println(value)
```

Printed output: `1994`

**Method:** It adds the parts, writes the sum again with `WriteRoman` and compares the two texts.

### `WriteCardinal`

**In plain words:** Spells a number in English, for example for a cheque.

**Call:** `numconv.WriteCardinal(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The number | 128 signed bits |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the words, in the short scale, without `and`.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteCardinal(big.NewInt(-121), make([]byte, 200))
fmt.Println(text)
```

Printed output: `minus one hundred twenty-one`

**Method:** Groups of one thousand, each with its scale name through undecillion.

### `WriteOrdinal`

**In plain words:** Spells a position in English, for example `twenty-first`.

**Call:** `numconv.WriteOrdinal(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The position | 0 to 2^128-1 |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the words.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `value` | The value is outside the range | Use 0 to 2^128-1 |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteOrdinal(big.NewInt(21), make([]byte, 200))
fmt.Println(text)
```

Printed output: `twenty-first`

**Method:** The cardinal words, with the last word changed to its ordinal form.

### `WriteOrdinalNumber`

**In plain words:** Writes a position in short form, for example `21st`.

**Call:** `numconv.WriteOrdinalNumber(value, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | `*big.Int` | none | The position | 0 to 2^128-1 |
| `out` | `[]byte` | bytes | Buffer for the text | Long enough for the text |

**Result:** the digits and the suffix.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `*InvalidInputError`, name `value` | The value is outside the range | Use 0 to 2^128-1 |
| `*LengthError`, name `out` | The buffer is too short | Give a longer buffer |

**Example:**

```go
text, _ := numconv.WriteOrdinalNumber(big.NewInt(21), make([]byte, 200))
fmt.Println(text)
```

Printed output: `21st`

**Method:** The decimal digits, then `th` for 11 to 13 modulo 100, otherwise `st`, `nd` or `rd` for a last digit of 1, 2 or 3, otherwise `th`.

## Errors

There are 4 sentinel errors and 4 error types. Each type matches its sentinel with `errors.Is`. Use `errors.As` to read the fields.

| Sentinel | Type | Fields | Text (same as the Rust `Display`) |
| --- | --- | --- | --- |
| `ErrInvalidInput` | `*InvalidInputError` | `Name`, `Reason` | `<name>: <reason>` |
| `ErrLength` | `*LengthError` | `Name`, `Expected`, `Found` | `<name>: length <found>, expected <expected>` |
| `ErrOverflow` | `*OverflowError` | `Function` | `<function>: the value does not fit` |
| `ErrWrite` | `*WriteError` | none | `the writer reported an error` |

## Number types

The Go functions take the steps of the Rust code with the same integer and float types. Rust `i128` and `u128` become `*big.Int` with a range check. Rust `u16` is `uint16`, `u32` is `uint32`, and a slice is a slice. The Go tests replay the same fixture rows as the Rust tests.

## Accuracy

All results are exact whole numbers or exact text. There is no rounding.

## Tests

The Go tests replay the rows of `tests/fixtures/values.tsv`. The Go steps of `tools/gate.sh` run these commands:

- `gofumpt -l` and `goimports -l`: print nothing.
- `go vet ./...`
- `staticcheck ./...`
- `golangci-lint run ./...` with `go/.golangci.yml`
- `go test -race -count=1 ./...`
- Cross builds for linux/arm64, darwin/arm64, windows/amd64, js/wasm and big-endian linux/s390x.

## Example

The example code is in `go/example_test.go`. `go test` runs it. The test `TestDocsGoHoldsTheExample` keeps this document equal to it.

```go
value, err := numconv.ParseCardinal("minus one hundred twenty-one")
if err != nil {
	fmt.Println("error:", err)
	return
}
fmt.Printf("value = %s\n", value.String())
```

```go
_, err := numconv.ParseRoman("IIII")
var bad *numconv.InvalidInputError
fmt.Printf("is invalid input: %t\n", errors.Is(err, numconv.ErrInvalidInput))
if errors.As(err, &bad) {
	fmt.Printf("name = %s\n", bad.Name)
	fmt.Printf("text = %s\n", err.Error())
}
```

<!-- expected output of go/example_test.go -->

```text
value = -121
is invalid input: true
name = text
text = text: must be a standard Roman numeral from I to MMMCMXCIX
```

## cgo package

The optional package `numconvcgo` calls the Rust code itself through the C library. It has the same 12 functions, with the same names and signatures as `numconv`, and the same error types.

- Import path: `github.com/ricemath/ricemath-numconv/go/cgo`.
- It needs cgo and a C compiler. Build the static library first, from the repository root:

```sh
cargo build --release -p ricemath-numconv-capi
```

- The package links `target/release/libricemath_numconv_capi.a`. With `CGO_ENABLED=0` the package has no function (only its comment is built).
- It gives the exact results of the Rust code. A test checks every row of `tests/fixtures/values.tsv` against both packages: on every row the two results are equal.

Results of one run of `go test -bench . ./cgo/` (CPU: Intel Xeon E5-2699 v4):

| Benchmark | ns/op |
| --- | --- |
| `BenchmarkParseCardinalGo` | 91 |
| `BenchmarkParseCardinalCgo` | 738 |
| `BenchmarkWriteRadixGo` | 227 |
| `BenchmarkWriteRadixCgo` | 810 |

Each call into C costs time, and the package copies the values between `big.Int` and the C structs. For these short texts the pure Go package is faster. Use `numconv` by default. Use `numconvcgo` only when you need the Rust code itself, for example to run the same library as your C or Rust programs.

## Release notes

Parts 1 to 4 of the Go port are done. The package version is `0.0.0`. Nothing is published.

## Help

Read the doc comment of each function with `go doc`. Report a fault with the input text and the error text.

## Technical notes

The package has no `require` line and no `go.sum`. The Rust code in `src/` is the reference for each rule.

---

https://justanyone.com

<!-- user-page -->
