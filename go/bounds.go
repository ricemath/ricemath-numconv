package numconv

import "math/big"

var (
	minI128 = new(big.Int).Neg(new(big.Int).Lsh(big.NewInt(1), 127))
	maxI128 = new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), 127), big.NewInt(1))
	maxU128 = new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), 128), big.NewInt(1))
)

// fitsI128 reports whether x is in the range of the Rust type i128.
func fitsI128(x *big.Int) bool { return x.Cmp(minI128) >= 0 && x.Cmp(maxI128) <= 0 }

// fitsU128 reports whether x is in the range of the Rust type u128.
func fitsU128(x *big.Int) bool { return x.Sign() >= 0 && x.Cmp(maxU128) <= 0 }

func checkI128(name string, x *big.Int) error {
	if x == nil || !fitsI128(x) {
		return &InvalidInputError{Name: name, Reason: "must fit in 128 signed bits"}
	}
	return nil
}

func checkU128(name string, x *big.Int) error {
	if x == nil || !fitsU128(x) {
		return &InvalidInputError{Name: name, Reason: "must fit in 128 unsigned bits"}
	}
	return nil
}

// digitBuffer copies the digits, which are in reverse order, to out.
// It leaves out unchanged when out is too short.
func digitBuffer(digits []byte, out []byte) (string, error) {
	if len(out) < len(digits) {
		return "", &LengthError{Name: "out", Expected: len(digits), Found: len(out)}
	}
	for i, b := range digits {
		out[len(digits)-1-i] = b
	}
	return string(out[:len(digits)]), nil
}
