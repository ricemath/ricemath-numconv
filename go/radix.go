package numconv

import "math/big"

func radixText() error {
	return &InvalidInputError{Name: "text", Reason: "must contain digits permitted by the base and sign rule"}
}

func checkBase(base uint32) error {
	if base < 2 || base > 36 {
		return &InvalidInputError{Name: "base", Reason: "must be from 2 to 36"}
	}
	return nil
}

// radixDigit reads one digit of the base, in either case.
func radixDigit(b byte, base uint32) (int64, error) {
	var v uint32
	switch {
	case b >= '0' && b <= '9':
		v = uint32(b - '0')
	case b >= 'a' && b <= 'z':
		v = uint32(b-'a') + 10
	case b >= 'A' && b <= 'Z':
		v = uint32(b-'A') + 10
	default:
		return 0, radixText()
	}
	if v >= base {
		return 0, radixText()
	}
	return int64(v), nil
}

func radixSymbol(v int64) byte {
	if v < 10 {
		return byte('0' + v)
	}
	return byte('a' + v - 10)
}

// step gives value*base + digit, and an *OverflowError when it leaves 128 signed bits.
func step(value *big.Int, base, digit int64, function string) (*big.Int, error) {
	next := new(big.Int).Mul(value, big.NewInt(base))
	next.Add(next, big.NewInt(digit))
	if !fitsI128(next) {
		return nil, &OverflowError{Function: function}
	}
	return next, nil
}

// WriteRadix writes value in base 2 to 36 with digits 0-9 and a-z, and a
// leading '-' for a negative value. It returns the text, which is the start
// of out.
//
// Formula: repeated division of |value| by base. The value and the base are
// pure numbers: they have no unit.
//
// Errors: *InvalidInputError with name "base" when base is not from 2 to 36,
// and *LengthError with name "out" when out is too short; out stays unchanged.
func WriteRadix(value *big.Int, base uint32, out []byte) (string, error) {
	if err := checkBase(base); err != nil {
		return "", err
	}
	if err := checkI128("value", value); err != nil {
		return "", err
	}
	mag := new(big.Int).Abs(value)
	b := new(big.Int).SetUint64(uint64(base))
	rem := new(big.Int)
	var digits []byte
	for {
		mag.DivMod(mag, b, rem)
		digits = append(digits, radixSymbol(rem.Int64()))
		if mag.Sign() == 0 {
			break
		}
	}
	if value.Sign() < 0 {
		digits = append(digits, '-')
	}
	return digitBuffer(digits, out)
}

// ParseRadix reads digits in base 2 to 36, in either case, with an optional
// leading '-'.
//
// Formula: Horner's method, magnitude = magnitude*base + digit, checked in
// 128 unsigned bits and then in 128 signed bits. The value is a pure number:
// it has no unit.
//
// Errors: *InvalidInputError with name "base" or "text", and *OverflowError
// with function "parse_radix" when the value does not fit in 128 signed bits.
func ParseRadix(text string, base uint32) (*big.Int, error) {
	if err := checkBase(base); err != nil {
		return nil, err
	}
	negative := len(text) > 0 && text[0] == '-'
	digits := text
	if negative {
		digits = text[1:]
	}
	if digits == "" {
		return nil, radixText()
	}
	overflow := &OverflowError{Function: "parse_radix"}
	mag := new(big.Int)
	b := new(big.Int).SetUint64(uint64(base))
	for i := 0; i < len(digits); i++ {
		d, err := radixDigit(digits[i], base)
		if err != nil {
			return nil, err
		}
		mag.Mul(mag, b)
		mag.Add(mag, big.NewInt(d))
		if mag.Cmp(maxU128) > 0 {
			return nil, overflow
		}
	}
	if negative {
		mag.Neg(mag)
	}
	if !fitsI128(mag) {
		return nil, overflow
	}
	return mag, nil
}

// WriteNegativeRadix writes value in base -2 to -36, with no sign. It
// returns the text, which is the start of out.
//
// Formula: repeated Euclidean division by base, then value = -quotient. The
// value and the base are pure numbers: they have no unit.
//
// Errors: *InvalidInputError with name "base" when base is not from 2 to 36
// (the base is -base), and *LengthError with name "out" when out is too
// short; out stays unchanged.
func WriteNegativeRadix(value *big.Int, base uint32, out []byte) (string, error) {
	if err := checkBase(base); err != nil {
		return "", err
	}
	if err := checkI128("value", value); err != nil {
		return "", err
	}
	v := new(big.Int).Set(value)
	b := new(big.Int).SetUint64(uint64(base))
	rem := new(big.Int)
	var digits []byte
	for {
		v.DivMod(v, b, rem)
		digits = append(digits, radixSymbol(rem.Int64()))
		v.Neg(v)
		if v.Sign() == 0 {
			break
		}
	}
	return digitBuffer(digits, out)
}

// ParseNegativeRadix reads digits in base -2 to -36, in either case, with no
// sign.
//
// Formula: Horner's method, value = value*(-base) + digit, checked in 128
// signed bits. The value is a pure number: it has no unit.
//
// Errors: *InvalidInputError with name "base" or "text", and *OverflowError
// with function "parse_negative_radix" when the value does not fit.
func ParseNegativeRadix(text string, base uint32) (*big.Int, error) {
	if err := checkBase(base); err != nil {
		return nil, err
	}
	if text == "" {
		return nil, radixText()
	}
	value := new(big.Int)
	for i := 0; i < len(text); i++ {
		d, err := radixDigit(text[i], base)
		if err != nil {
			return nil, err
		}
		if value, err = step(value, -int64(base), d, "parse_negative_radix"); err != nil {
			return nil, err
		}
	}
	return value, nil
}

// WriteBalancedTernary writes value in balanced ternary with the digits '-',
// '0' and '+'. It returns the text, which is the start of out.
//
// Formula: repeated Euclidean division by 3; a remainder 2 gives '-' and
// carries 1. The value is a pure number: it has no unit.
//
// Errors: *LengthError with name "out" when out is too short; out stays
// unchanged.
func WriteBalancedTernary(value *big.Int, out []byte) (string, error) {
	if err := checkI128("value", value); err != nil {
		return "", err
	}
	v := new(big.Int).Set(value)
	three := big.NewInt(3)
	rem := new(big.Int)
	var digits []byte
	for {
		v.DivMod(v, three, rem)
		switch rem.Int64() {
		case 0:
			digits = append(digits, '0')
		case 1:
			digits = append(digits, '+')
		default:
			v.Add(v, big.NewInt(1))
			digits = append(digits, '-')
		}
		if v.Sign() == 0 {
			break
		}
	}
	return digitBuffer(digits, out)
}

// ParseBalancedTernary reads balanced ternary digits '-', '0' and '+'.
//
// Formula: Horner's method, value = value*3 + digit, with digits -1, 0 and
// 1, checked in 128 signed bits. The value is a pure number: it has no unit.
//
// Errors: *InvalidInputError with name "text", and *OverflowError with
// function "parse_balanced_ternary" when the value does not fit.
func ParseBalancedTernary(text string) (*big.Int, error) {
	if text == "" {
		return nil, radixText()
	}
	value := new(big.Int)
	for i := 0; i < len(text); i++ {
		var d int64
		switch text[i] {
		case '-':
			d = -1
		case '0':
		case '+':
			d = 1
		default:
			return nil, radixText()
		}
		var err error
		if value, err = step(value, 3, d, "parse_balanced_ternary"); err != nil {
			return nil, err
		}
	}
	return value, nil
}
