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

	numconv "ricemath.com/numconv"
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
		return (*C.uint8_t)(unsafe.Pointer(&spare[0]))
	}
	return (*C.uint8_t)(unsafe.Pointer(&b[0]))
}

func textOf(s string) *C.uint8_t {
	if s == "" {
		return (*C.uint8_t)(unsafe.Pointer(&spare[0]))
	}
	return (*C.uint8_t)(unsafe.Pointer(unsafe.StringData(s)))
}

func detailText(p *C.uint8_t, n C.size_t) string {
	if p == nil {
		return ""
	}
	return C.GoStringN((*C.char)(unsafe.Pointer(p)), C.int(n))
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
	return C.RmI128{high: C.int64_t(int64(high)), low: C.uint64_t(low)}, nil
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

// parseWith runs a C parser on the bytes of text and maps its status.
func parseWith(text string, call func(in *C.uint8_t, n C.size_t, d *C.RmDetail) C.int32_t) error {
	var d C.RmDetail
	return statusError(call(textOf(text), C.size_t(len(text)), &d), &d)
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
	err := parseWith(text, func(in *C.uint8_t, n C.size_t, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_parse_roman(in, n, &out, d)
	})
	return uint16(out), err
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

// Fraction is a reduced fraction with signed and unsigned 128-bit parts.
type Fraction = numconv.Fraction

// Mixed holds a whole part and a signed, reduced fractional remainder.
type Mixed = numconv.Mixed

// Rounding selects the rule for the last decimal digit.
type Rounding = numconv.Rounding

// Decimal rounding rules match package numconv.
const (
	HalfEven   = numconv.HalfEven
	HalfUp     = numconv.HalfUp
	TowardZero = numconv.TowardZero
)

func fromUnsigned(v C.RmU128) *big.Int {
	r := new(big.Int).SetUint64(uint64(v.high))
	r.Lsh(r, 64)
	return r.Add(r, new(big.Int).SetUint64(uint64(v.low)))
}

func fractionWith(call func(*C.RmI128, *C.RmU128, *C.RmDetail) C.int32_t) (Fraction, error) {
	var num C.RmI128
	var den C.RmU128
	var d C.RmDetail
	if err := statusError(call(&num, &den, &d), &d); err != nil {
		return Fraction{}, err
	}
	return Fraction{Num: fromSigned(num), Den: fromUnsigned(den)}, nil
}

// fractionInputs checks the Go integer range before crossing the C boundary.
func fractionInputs(num, den *big.Int) (C.RmI128, C.RmU128, error) {
	n, err := signed(num)
	if err != nil {
		return C.RmI128{}, C.RmU128{}, &numconv.InvalidInputError{Name: "num", Reason: "must fit in a signed 128-bit integer"}
	}
	d, err := fractionDen(den)
	return n, d, err
}

func fractionDen(den *big.Int) (C.RmU128, error) {
	d, err := unsigned(den)
	if err != nil {
		return C.RmU128{}, &numconv.InvalidInputError{Name: "den", Reason: "must fit in an unsigned 128-bit integer"}
	}
	return d, nil
}

// DecimalTextToFraction reads an exact decimal, such as "-0.75" = -3/4.
// Invalid text gives ErrInvalidInput; a value outside 128 bits gives ErrOverflow.
func DecimalTextToFraction(text string) (Fraction, error) {
	return fractionWith(func(n *C.RmI128, d *C.RmU128, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_decimal_text_to_fraction(textOf(text), C.size_t(len(text)), n, d, detail)
	})
}

// FloatToFractionExact gives the exact fraction of a double, such as 0.5 = 1/2.
// Nonfinite input gives ErrInvalidInput; a value outside 128 bits gives ErrOverflow.
func FloatToFractionExact(x float64) (Fraction, error) {
	return fractionWith(func(n *C.RmI128, d *C.RmU128, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_float_to_fraction_exact(C.double(x), n, d, detail)
	})
}

// BestFractionExact finds the nearest fraction with a bounded denominator.
// For example, 3/8 with limit 4 gives 1/3. Ties use the smaller denominator.
// Invalid integers or a zero denominator or limit give ErrInvalidInput.
// A result outside 128 bits gives ErrOverflow.
func BestFractionExact(num, den *big.Int, maxDenominator uint64) (Fraction, error) {
	if maxDenominator == 0 {
		return Fraction{}, &numconv.InvalidInputError{Name: "max_denominator", Reason: "must be at least 1"}
	}
	n, d, err := fractionInputs(num, den)
	if err != nil {
		return Fraction{}, err
	}
	return fractionWith(func(outN *C.RmI128, outD *C.RmU128, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_best_fraction_exact(n, d, C.uint64_t(maxDenominator), outN, outD, detail)
	})
}

// BestFraction finds the nearest fraction of x with the given denominator limit.
// For example, 0.5 with limit 2 gives 1/2. Nonfinite input or a zero limit
// gives ErrInvalidInput; a value outside 128 bits gives ErrOverflow.
func BestFraction(x float64, maxDenominator uint64) (Fraction, error) {
	return fractionWith(func(n *C.RmI128, d *C.RmU128, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_best_fraction(C.double(x), C.uint64_t(maxDenominator), n, d, detail)
	})
}

// BestFractionText finds the nearest fraction of an exact decimal text.
// For example, "0.5" with limit 2 gives 1/2. Invalid text or a zero limit
// gives ErrInvalidInput; a value outside 128 bits gives ErrOverflow.
func BestFractionText(text string, maxDenominator uint64) (Fraction, error) {
	return fractionWith(func(n *C.RmI128, d *C.RmU128, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_best_fraction_text(textOf(text), C.size_t(len(text)), C.uint64_t(maxDenominator), n, d, detail)
	})
}

// NearestFractionOf rounds x to a multiple of 1/denominator, with ties to even.
// For example, 1.5 with denominator 2 gives whole 1 and remainder 1/2.
// Nonfinite input or a zero denominator gives ErrInvalidInput;
// a result outside 128 bits gives ErrOverflow.
func NearestFractionOf(x float64, denominator uint64) (Mixed, error) {
	return mixedWith(func(whole, num *C.RmI128, den *C.RmU128, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_nearest_fraction_of(C.double(x), C.uint64_t(denominator), whole, num, den, d)
	})
}

func mixedWith(call func(*C.RmI128, *C.RmI128, *C.RmU128, *C.RmDetail) C.int32_t) (Mixed, error) {
	var whole, num C.RmI128
	var den C.RmU128
	var d C.RmDetail
	if err := statusError(call(&whole, &num, &den, &d), &d); err != nil {
		return Mixed{}, err
	}
	return Mixed{Whole: fromSigned(whole), Num: fromSigned(num), Den: fromUnsigned(den)}, nil
}

// NearestFractionError gives x minus its rounded multiple of 1/denominator.
// For example, 0.5 with denominator 2 gives zero. Errors are the same as
// NearestFractionOf: ErrInvalidInput or ErrOverflow.
func NearestFractionError(x float64, denominator uint64) (float64, error) {
	out, err := scalarWith(func(out *C.double, d *C.RmDetail) C.int32_t {
		return C.rm_numconv_nearest_fraction_error(C.double(x), C.uint64_t(denominator), out, d)
	})
	return float64(out), err
}

func scalarWith[T any](call func(*T, *C.RmDetail) C.int32_t) (T, error) {
	var out T
	var d C.RmDetail
	err := statusError(call(&out, &d), &d)
	return out, err
}

// fractionWriter has space for 128-bit whole parts and 100 decimal places.
func fractionWriter(call func(*C.uint8_t, C.size_t, *C.size_t, *C.RmDetail) C.int32_t) (string, error) {
	var out [256]byte
	return writeWith(out[:], call)
}

// WriteMixed writes a reduced mixed number, such as 5/2 as "2 1/2".
// Invalid integers or a zero denominator give ErrInvalidInput.
func WriteMixed(num, den *big.Int) (string, error) {
	n, d, err := fractionInputs(num, den)
	if err != nil {
		return "", err
	}
	return fractionWriter(func(b *C.uint8_t, size C.size_t, needed *C.size_t, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_mixed(n, d, b, size, needed, detail)
	})
}

// WriteFraction writes a reduced fraction, such as 2/4 as "1/2".
// Invalid integers or a zero denominator give ErrInvalidInput.
func WriteFraction(num, den *big.Int) (string, error) {
	n, d, err := fractionInputs(num, den)
	if err != nil {
		return "", err
	}
	return fractionWriter(func(b *C.uint8_t, size C.size_t, needed *C.size_t, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_fraction(n, d, b, size, needed, detail)
	})
}

// ParseFraction reads a fraction or mixed number, such as "2½" = 5/2.
// Invalid text gives ErrInvalidInput; a value outside 128 bits gives ErrOverflow.
func ParseFraction(text string) (Fraction, error) {
	return fractionWith(func(n *C.RmI128, d *C.RmU128, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_parse_fraction(textOf(text), C.size_t(len(text)), n, d, detail)
	})
}

// IsTerminatingDecimal reports whether 1/den has a finite decimal form.
// For example, 8 gives true. Invalid or zero denominators give false.
func IsTerminatingDecimal(den *big.Int) bool {
	d, err := fractionDen(den)
	if err != nil {
		return false
	}
	out, err := scalarWith(func(out *C.uint8_t, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_is_terminating_decimal(d, out, detail)
	})
	return err == nil && out != 0
}

// DecimalDigitsNeeded gives the decimal places needed to write 1/den exactly.
// For example, 8 needs 3 places. Invalid, zero or nonterminating denominators
// give ErrInvalidInput.
func DecimalDigitsNeeded(den *big.Int) (uint, error) {
	d, err := fractionDen(den)
	if err != nil {
		return 0, err
	}
	out, err := scalarWith(func(out *C.uint32_t, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_decimal_digits_needed(d, out, detail)
	})
	return uint(out), err
}

// FractionToDecimalText writes num/den with 0 to 100 decimal places.
// For example, 1/8 with 2 places and HalfEven gives "0.12", exact false.
// Invalid integers, a zero denominator, invalid digits or an unknown rounding
// rule give ErrInvalidInput. Intermediate values can give ErrOverflow.
func FractionToDecimalText(num, den *big.Int, digits int, rounding Rounding) (string, bool, error) {
	n, d, err := fractionInputs(num, den)
	if err != nil {
		return "", false, err
	}
	if den.Sign() == 0 {
		return "", false, &numconv.InvalidInputError{Name: "den", Reason: "must not be zero"}
	}
	if digits < 0 || digits > 100 {
		return "", false, &numconv.InvalidInputError{Name: "digits", Reason: "must be at most 100"}
	}
	if rounding != HalfEven && rounding != HalfUp && rounding != TowardZero {
		return "", false, &numconv.InvalidInputError{Name: "rounding", Reason: "must be half-even, half-up or toward-zero"}
	}
	var exact C.uint8_t
	text, err := fractionWriter(func(b *C.uint8_t, size C.size_t, needed *C.size_t, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_fraction_to_decimal_text(n, d, C.uint32_t(digits), C.uint32_t(rounding), b, size, needed, &exact, detail)
	})
	return text, exact != 0, err
}

// WriteFeetInches writes inches as feet, inches and a reduced fraction.
// For example, 18.5 with denominator 2 gives `1' 6 1/2"`.
// Nonfinite input or a zero denominator gives ErrInvalidInput;
// a result outside 128 bits gives ErrOverflow.
func WriteFeetInches(totalInches float64, denominator uint64) (string, error) {
	return fractionWriter(func(b *C.uint8_t, size C.size_t, needed *C.size_t, detail *C.RmDetail) C.int32_t {
		return C.rm_numconv_write_feet_inches(C.double(totalInches), C.uint64_t(denominator), b, size, needed, detail)
	})
}
