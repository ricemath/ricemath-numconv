//go:build cgo

package numconvcgo

/*
#cgo CFLAGS: -I${SRCDIR}/../../capi/include
#cgo LDFLAGS: ${SRCDIR}/../../target/release/libricemath_numconv_capi.a -ldl -lpthread -lm
#include "ricemath_numconv.h"
*/
import "C"

import (
	"fmt"
	"io"
	"math/big"
	"unsafe"

	numconv "github.com/ricemath/ricemath-numconv/go"
)

var (
	mask64  = new(big.Int).SetUint64(^uint64(0))
	maxU128 = new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), 128), big.NewInt(1))
	maxI128 = new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), 127), big.NewInt(1))
	minI128 = new(big.Int).Neg(new(big.Int).Lsh(big.NewInt(1), 127))
)

// spare is a valid address for an empty input or an empty buffer: the C
// library rejects a null pointer even when the length is zero.
var spare [1]byte

func bytesOf(b []byte) *C.uint8_t {
	if len(b) == 0 {
		return (*C.uint8_t)(unsafe.Pointer(&spare[0])) //nolint:gosec // C boundary: valid address for an empty slice
	}
	return (*C.uint8_t)(unsafe.Pointer(&b[0])) //nolint:gosec // C boundary: pointer to the first byte
}

func textOf(s string) *C.uint8_t {
	if s == "" {
		return (*C.uint8_t)(unsafe.Pointer(&spare[0])) //nolint:gosec // C boundary: valid address for empty text
	}
	return (*C.uint8_t)(unsafe.Pointer(unsafe.StringData(s))) //nolint:gosec // C boundary: pointer to the text bytes
}

func detailText(p *C.uint8_t, n C.size_t) string {
	if p == nil {
		return ""
	}
	return C.GoStringN((*C.char)(unsafe.Pointer(p)), C.int(n)) //nolint:gosec // C boundary: static bytes of the detail
}

// statusError maps a status and its detail to the error of package numconv.
func statusError(status C.int32_t, d *C.RmDetail) error {
	name, reason := detailText(d.argument, d.argument_len), detailText(d.reason, d.reason_len)
	switch status {
	case C.RM_NUMCONV_OK:
		return nil
	case C.RM_NUMCONV_INVALID, C.RM_NUMCONV_NULL:
		return &numconv.InvalidInputError{Name: name, Reason: reason}
	case C.RM_NUMCONV_LENGTH:
		return &numconv.LengthError{Name: name, Expected: int(d.expected), Found: int(d.found)}
	case C.RM_NUMCONV_OVERFLOW:
		return &numconv.OverflowError{Function: name}
	default:
		return fmt.Errorf("numconvcgo: internal error, status %d: %s", int(status), reason)
	}
}

// signed makes the C value of a signed 128-bit integer.
func signed(v *big.Int) (C.RmI128, error) {
	if v == nil || v.Cmp(minI128) < 0 || v.Cmp(maxI128) > 0 {
		return C.RmI128{}, &numconv.InvalidInputError{Name: "value", Reason: "must fit in 128 signed bits"}
	}
	u := new(big.Int).And(v, maxU128) // two's complement
	high := new(big.Int).Rsh(u, 64).Uint64()
	low := new(big.Int).And(u, mask64).Uint64()
	return C.RmI128{high: C.int64_t(int64(high)), low: C.uint64_t(low)}, nil //nolint:gosec // two's complement halves
}

func unsigned(v *big.Int) (C.RmU128, error) {
	if v == nil || v.Sign() < 0 || v.Cmp(maxU128) > 0 {
		return C.RmU128{}, &numconv.InvalidInputError{Name: "value", Reason: "must fit in 128 unsigned bits"}
	}
	high := new(big.Int).Rsh(v, 64).Uint64()
	low := new(big.Int).And(v, mask64).Uint64()
	return C.RmU128{high: C.uint64_t(high), low: C.uint64_t(low)}, nil
}

func fromSigned(v C.RmI128) *big.Int {
	r := big.NewInt(int64(v.high))
	r.Lsh(r, 64)
	return r.Add(r, new(big.Int).SetUint64(uint64(v.low)))
}

// writeWith runs a C writer on out and returns the text, which is the start of out.
func writeWith(out []byte, call func(buf *C.uint8_t, size C.size_t, needed *C.size_t, d *C.RmDetail) C.int32_t) (string, error) {
	var needed C.size_t
	var d C.RmDetail
	if status := call(bytesOf(out), C.size_t(len(out)), &needed, &d); status != C.RM_NUMCONV_OK {
		return "", statusError(status, &d)
	}
	return string(out[:int(needed)]), nil
}

type writeFn[V any] func(V, *C.uint8_t, C.size_t, *C.size_t, *C.RmDetail) C.int32_t

// writeValue converts the value, then runs the C writer fn.
func writeValue[V any](v V, err error, out []byte, fn writeFn[V]) (string, error) {
	if err != nil {
		return "", err
	}
	return writeWith(out, func(b *C.uint8_t, n C.size_t, nd *C.size_t, d *C.RmDetail) C.int32_t {
		return fn(v, b, n, nd, d)
	})
}

func writeSigned(value *big.Int, out []byte, fn writeFn[C.RmI128]) (string, error) {
	v, err := signed(value)
	return writeValue(v, err, out, fn)
}

func writeUnsigned(value *big.Int, out []byte, fn writeFn[C.RmU128]) (string, error) {
	v, err := unsigned(value)
	return writeValue(v, err, out, fn)
}

// parseInt runs a C parser that gives a 128-bit integer.
func parseInt(text string, call func(in *C.uint8_t, n C.size_t, out *C.RmI128, d *C.RmDetail) C.int32_t) (*big.Int, error) {
	var out C.RmI128
	var d C.RmDetail
	if status := call(textOf(text), C.size_t(len(text)), &out, &d); status != C.RM_NUMCONV_OK {
		return nil, statusError(status, &d)
	}
	return fromSigned(out), nil
}

// WriteRoman calls the Rust function write_roman. Errors are as in numconv.WriteRoman.
func WriteRoman(value uint16, out io.Writer) error {
	var buf [16]byte
	text, err := writeWith(buf[:], func(b *C.uint8_t, n C.size_t, needed *C.size_t, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_roman(C.uint16_t(value), b, n, needed, d)
	})
	if err != nil {
		return err
	}
	if _, err := io.WriteString(out, text); err != nil {
		return &numconv.WriteError{}
	}
	return nil
}

// ParseRoman calls the Rust function parse_roman.
func ParseRoman(text string) (uint16, error) {
	var out C.uint16_t
	var d C.RmDetail
	if status := C.rm_numconv_parse_roman(textOf(text), C.size_t(len(text)), &out, &d); status != C.RM_NUMCONV_OK {
		return 0, statusError(status, &d)
	}
	return uint16(out), nil
}

// WriteCardinal calls the Rust function write_cardinal.
func WriteCardinal(value *big.Int, out []byte) (string, error) {
	return writeSigned(value, out, func(v C.RmI128, b *C.uint8_t, n C.size_t, nd *C.size_t, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_cardinal(v, b, n, nd, d)
	})
}

// ParseCardinal calls the Rust function parse_cardinal.
func ParseCardinal(text string) (*big.Int, error) {
	return parseInt(text, func(in *C.uint8_t, n C.size_t, out *C.RmI128, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_parse_cardinal(in, n, out, d)
	})
}

// WriteOrdinal calls the Rust function write_ordinal.
func WriteOrdinal(value *big.Int, out []byte) (string, error) {
	return writeUnsigned(value, out, func(v C.RmU128, b *C.uint8_t, n C.size_t, nd *C.size_t, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_ordinal(v, b, n, nd, d)
	})
}

// WriteOrdinalNumber calls the Rust function write_ordinal_number.
func WriteOrdinalNumber(value *big.Int, out []byte) (string, error) {
	return writeUnsigned(value, out, func(v C.RmU128, b *C.uint8_t, n C.size_t, nd *C.size_t, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_ordinal_number(v, b, n, nd, d)
	})
}

// WriteRadix calls the Rust function write_radix.
func WriteRadix(value *big.Int, base uint32, out []byte) (string, error) {
	return writeSigned(value, out, func(v C.RmI128, b *C.uint8_t, n C.size_t, nd *C.size_t, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_radix(v, C.uint32_t(base), b, n, nd, d)
	})
}

// ParseRadix calls the Rust function parse_radix.
func ParseRadix(text string, base uint32) (*big.Int, error) {
	return parseInt(text, func(in *C.uint8_t, n C.size_t, out *C.RmI128, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_parse_radix(in, n, C.uint32_t(base), out, d)
	})
}

// WriteNegativeRadix calls the Rust function write_negative_radix.
func WriteNegativeRadix(value *big.Int, base uint32, out []byte) (string, error) {
	return writeSigned(value, out, func(v C.RmI128, b *C.uint8_t, n C.size_t, nd *C.size_t, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_negative_radix(v, C.uint32_t(base), b, n, nd, d)
	})
}

// ParseNegativeRadix calls the Rust function parse_negative_radix.
func ParseNegativeRadix(text string, base uint32) (*big.Int, error) {
	return parseInt(text, func(in *C.uint8_t, n C.size_t, out *C.RmI128, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_parse_negative_radix(in, n, C.uint32_t(base), out, d)
	})
}

// WriteBalancedTernary calls the Rust function write_balanced_ternary.
func WriteBalancedTernary(value *big.Int, out []byte) (string, error) {
	return writeSigned(value, out, func(v C.RmI128, b *C.uint8_t, n C.size_t, nd *C.size_t, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_balanced_ternary(v, b, n, nd, d)
	})
}

// ParseBalancedTernary calls the Rust function parse_balanced_ternary.
func ParseBalancedTernary(text string) (*big.Int, error) {
	return parseInt(text, func(in *C.uint8_t, n C.size_t, out *C.RmI128, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_parse_balanced_ternary(in, n, out, d)
	})
}
