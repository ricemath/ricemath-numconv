// Package numconv converts whole numbers and fractions to and from text.
//
// It writes Roman numerals, English number names, digits in any base from 2
// to 36, fractions, best fractions and mixed numbers, and reads them back.
// The arithmetic is exact integer arithmetic.
//
// Example: read English number words.
//
//	value, err := numconv.ParseCardinal("minus one hundred twenty-one")
//	if err != nil {
//		return
//	}
//	fmt.Println(value.String())
//
// The functions are listed in the README of this module (go/README.md) and in
// the godoc of each file of the package. The package is a pure Go port of the
// Rust crate ricemath-numconv of this repository, and uses the Go standard
// library only.
package numconv
