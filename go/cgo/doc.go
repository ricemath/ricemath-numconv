// Package numconvcgo is an optional package that calls the Rust code of
// ricemath-numconv itself, through the C library of the directory capi.
//
// The package needs cgo and the static library
// target/release/libricemath_numconv_capi.a. Build the library first with
// "cargo build --release -p ricemath-numconv-capi". With CGO_ENABLED=0 only
// this comment is built: the package then has no function.
//
// It covers all 26 functions of package numconv with the same names and
// signatures. Fraction, Mixed, Rounding and the rounding constants are
// aliases of the pure Go types and constants.
//
// An error from the C library becomes an error type of package numconv with
// the fields of the C error record. The pure Go package numconv is the
// default: use this package only when you need the exact Rust results.
package numconvcgo
