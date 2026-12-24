// Package numconv converts numbers between units and notations.
//
// It is a pure Go port of the Rust crate ricemath-numconv of this
// repository. It uses the Go standard library only. The units are the units
// of src/lib.rs of the crate. Each function takes the Go type of the Rust
// argument: float64 for f64, uint64 for u64, int64 for i64, int for usize and
// a slice for a slice.
package numconv

// Version is the version of the package.
const Version = "0.1.0"
