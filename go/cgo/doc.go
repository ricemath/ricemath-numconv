// Package numconvcgo is an optional package that calls the Rust code of
// ricemath-numconv itself, through the C library of the directory capi.
//
// The package needs cgo and the static library
// target/release/libricemath_numconv_capi.a. Build the library first with
// "cargo build --release -p ricemath-numconv-capi". With CGO_ENABLED=0 only
// this comment is built: the package then has no function.
//
// It covers the 12 functions that the C header declares, with the names and
// signatures of package numconv: WriteRoman, ParseRoman, WriteCardinal,
// ParseCardinal, WriteOrdinal, WriteOrdinalNumber, WriteRadix, ParseRadix,
// WriteNegativeRadix, ParseNegativeRadix, WriteBalancedTernary and
// ParseBalancedTernary. Every Rust function has a C function, so no function
// stays in the pure Go package only.
//
// An error from the C library becomes an error type of package numconv with
// the fields of the C error record. The pure Go package numconv is the
// default: use this package only when you need the exact Rust results.
package numconvcgo
