package numconv

import (
	"math"
	"math/big"
	"strings"
)

// Fraction is a fraction in lowest terms. Num is a signed 128-bit value and
// Den is an unsigned 128-bit value of at least 1. Both are always set.
type Fraction struct {
	Num *big.Int
	Den *big.Int
}

// Mixed is the result of NearestFractionOf: the whole part, the numerator
// with the sign of the value, and the denominator of the remainder.
type Mixed struct {
	Whole *big.Int
	Num   *big.Int
	Den   *big.Int
}

// Rounding says how FractionToDecimalText rounds the last digit.
type Rounding int

// The rounding rules of FractionToDecimalText.
const (
	HalfEven Rounding = iota
	HalfUp
	TowardZero
)

var (
	bigOne = big.NewInt(1)
	bigTen = big.NewInt(10)
)

func invalid(name, reason string) error { return &InvalidInputError{Name: name, Reason: reason} }

func errDenZero() error { return invalid("den", "must not be zero") }
func errMaxDen() error  { return invalid("max_denominator", "must be at least 1") }
func errDenominator() error {
	return invalid("denominator", "must be at least 1")
}

func errText() error {
	return invalid("text", "must be a decimal number, a fraction or a mixed number")
}
func errNotFinite() error { return invalid("x", "must be finite") }
func overflowOf(function string) error {
	return &OverflowError{Function: function}
}

// checkU reports an error when v is not in the range of a u128.
func checkU(v *big.Int) error {
	if v == nil || v.Sign() < 0 || v.Cmp(maxU128) > 0 {
		return invalid("den", "must fit in an unsigned 128-bit integer")
	}
	return nil
}

// checkI reports an error when v is not in the range of an i128.
func checkI(v *big.Int) error {
	if v == nil || v.Cmp(minI128) < 0 || v.Cmp(maxI128) > 0 {
		return invalid("num", "must fit in a signed 128-bit integer")
	}
	return nil
}

// fitsU reports whether v is a u128.
func fitsU(v *big.Int) bool { return v.Sign() >= 0 && v.Cmp(maxU128) <= 0 }

// signed gives +-magnitude, or an overflow error when it is not an i128.
func signed(negative bool, magnitude *big.Int, function string) (*big.Int, error) {
	v := new(big.Int).Set(magnitude)
	if negative {
		v.Neg(v)
	}
	if v.Cmp(minI128) < 0 || v.Cmp(maxI128) > 0 {
		return nil, overflowOf(function)
	}
	return v, nil
}

func reduce(negative bool, n, d *big.Int, function string) (Fraction, error) {
	if d.Sign() == 0 {
		return Fraction{}, errDenZero()
	}
	g := new(big.Int).GCD(nil, nil, n, d)
	if g.Sign() == 0 {
		g.SetInt64(1)
	}
	num, err := signed(negative, new(big.Int).Quo(n, g), function)
	if err != nil {
		return Fraction{}, err
	}
	return Fraction{Num: num, Den: new(big.Int).Quo(d, g)}, nil
}

// decompose splits a finite double into sign, mantissa and binary exponent.
func decompose(x float64) (negative bool, m uint64, e int, err error) {
	bits := math.Float64bits(x)
	negative = bits>>63 == 1
	exponent := int((bits >> 52) & 0x7FF)
	fraction := bits & (1<<52 - 1)
	switch exponent {
	case 0x7FF:
		return false, 0, 0, errNotFinite()
	case 0:
		return negative, fraction, -1074, nil
	}
	return negative, fraction | 1<<52, exponent - 1075, nil
}

func digitsOnly(s string) bool {
	for i := 0; i < len(s); i++ {
		if s[i] < '0' || s[i] > '9' {
			return false
		}
	}
	return true
}

func splitSign(text string) (bool, string) {
	if text != "" && text[0] == '-' {
		return true, text[1:]
	}
	if text != "" && text[0] == '+' {
		return false, text[1:]
	}
	return false, text
}

func exponentOf(text string) (int64, error) {
	negative, digits := splitSign(text)
	if digits == "" || !digitsOnly(digits) {
		return 0, errText()
	}
	var value int64
	for i := 0; i < len(digits); i++ {
		value = min(value*10+int64(digits[i]-'0'), 1_000_000)
	}
	if negative {
		value = -value
	}
	return value, nil
}

// pow10 gives 10^exponent, or an overflow error when it is not a u128.
func pow10(exponent int64, function string) (*big.Int, error) {
	if exponent < 0 || exponent > 38 {
		return nil, overflowOf(function)
	}
	return new(big.Int).Exp(bigTen, big.NewInt(exponent), nil), nil
}

// DecimalTextToFraction reads a decimal text such as "-0.75" or "1.5e-3" and
// gives the exact fraction in lowest terms. A text that is not a decimal
// number gives ErrInvalidInput; a value that does not fit gives ErrOverflow.
func DecimalTextToFraction(text string) (Fraction, error) {
	const name = "decimal_text_to_fraction"
	negative, body := splitSign(text)
	mantissa, exponent := body, int64(0)
	if i := strings.IndexAny(body, "eE"); i >= 0 {
		var err error
		if exponent, err = exponentOf(body[i+1:]); err != nil {
			return Fraction{}, err
		}
		mantissa = body[:i]
	}
	whole, fraction, _ := strings.Cut(mantissa, ".")
	if len(whole)+len(fraction) == 0 || !digitsOnly(whole) || !digitsOnly(fraction) {
		return Fraction{}, errText()
	}
	fraction = strings.TrimRight(fraction, "0")
	value := new(big.Int)
	for _, digits := range []string{whole, fraction} {
		for i := 0; i < len(digits); i++ {
			value.Mul(value, bigTen).Add(value, big.NewInt(int64(digits[i]-'0')))
			if !fitsU(value) {
				return Fraction{}, overflowOf(name)
			}
		}
	}
	if value.Sign() == 0 {
		return Fraction{Num: new(big.Int), Den: big.NewInt(1)}, nil
	}
	scale := exponent - int64(len(fraction))
	rem := new(big.Int)
	for {
		q, r := new(big.Int).QuoRem(value, bigTen, rem)
		if r.Sign() != 0 {
			break
		}
		value, scale = q, scale+1
	}
	if scale >= 0 {
		p, err := pow10(scale, name)
		if err != nil {
			return Fraction{}, err
		}
		n := new(big.Int).Mul(value, p)
		if !fitsU(n) {
			return Fraction{}, overflowOf(name)
		}
		return reduce(negative, n, bigOne, name)
	}
	p, err := pow10(-scale, name)
	if err != nil {
		return Fraction{}, err
	}
	return reduce(negative, value, p, name)
}

// FloatToFractionExact gives the exact value of a finite double as a fraction.
// NaN and infinity give ErrInvalidInput; a value that does not fit gives
// ErrOverflow.
func FloatToFractionExact(x float64) (Fraction, error) {
	const name = "float_to_fraction_exact"
	negative, m, e, err := decompose(x)
	if err != nil {
		return Fraction{}, err
	}
	if m == 0 {
		return Fraction{Num: new(big.Int), Den: big.NewInt(1)}, nil
	}
	for m&1 == 0 {
		m >>= 1
		e++
	}
	mb := new(big.Int).SetUint64(m)
	if e >= 0 {
		if mb.BitLen()+e >= 128 {
			return Fraction{}, overflowOf(name)
		}
		n, err := signed(negative, mb.Lsh(mb, uint(e)), name)
		return Fraction{Num: n, Den: big.NewInt(1)}, err
	}
	if -e > 127 {
		return Fraction{}, overflowOf(name)
	}
	n, err := signed(negative, mb, name)
	return Fraction{Num: n, Den: new(big.Int).Lsh(bigOne, uint(-e))}, err
}

func bestMagnitude(n, d *big.Int, maxDen uint64) (*big.Int, *big.Int, error) {
	const name = "best_fraction_exact"
	limit := new(big.Int).SetUint64(maxDen)
	p0, q0, p1, q1 := big.NewInt(0), big.NewInt(1), big.NewInt(1), big.NewInt(0)
	n, d = new(big.Int).Set(n), new(big.Int).Set(d)
	for {
		a, rest := new(big.Int).QuoRem(n, d, new(big.Int))
		q2 := new(big.Int).Mul(a, q1)
		q2.Add(q2, q0)
		if q2.Cmp(limit) > 0 {
			break
		}
		p2 := new(big.Int).Mul(a, p1)
		p2.Add(p2, p0)
		if !fitsU(p2) {
			return nil, nil, overflowOf(name)
		}
		p0, q0, p1, q1 = p1, q1, p2, q2
		n, d = d, rest
	}
	k := new(big.Int).Sub(limit, q0)
	k.Quo(k, q1)
	// The tail is n/d. The convergent is nearer when d (q0 + 2 k q1) < q1 n.
	left := new(big.Int).Mul(k, q1)
	left.Lsh(left, 1).Add(left, q0).Mul(left, d)
	right := new(big.Int).Mul(q1, n)
	candidate := func() (*big.Int, *big.Int, error) {
		p := new(big.Int).Mul(k, p1)
		p.Add(p, p0)
		if !fitsU(p) {
			return nil, nil, overflowOf(name)
		}
		q := new(big.Int).Mul(k, q1)
		return p, q.Add(q, q0), nil
	}
	switch left.Cmp(right) {
	case -1:
		return p1, q1, nil
	case 1:
		return candidate()
	}
	p, q, err := candidate()
	if err != nil {
		return nil, nil, err
	}
	if q1.Cmp(q) <= 0 {
		return p1, q1, nil
	}
	return p, q, nil
}

// BestFractionExact gives the fraction nearest to num/den with a denominator
// of at most maxDenominator. A tie goes to the smaller denominator. Num must
// fit in an i128 and den in a u128. A zero den or maxDenominator gives
// ErrInvalidInput.
func BestFractionExact(num, den *big.Int, maxDenominator uint64) (Fraction, error) {
	const name = "best_fraction_exact"
	if maxDenominator < 1 {
		return Fraction{}, errMaxDen()
	}
	if err := checkI(num); err != nil {
		return Fraction{}, err
	}
	if err := checkU(den); err != nil {
		return Fraction{}, err
	}
	negative := num.Sign() < 0
	r, err := reduce(false, new(big.Int).Abs(num), den, name)
	if err != nil {
		return Fraction{}, err
	}
	if r.Den.Cmp(new(big.Int).SetUint64(maxDenominator)) <= 0 {
		return reduce(negative, r.Num, r.Den, name)
	}
	p, q, err := bestMagnitude(r.Num, r.Den, maxDenominator)
	if err != nil {
		return Fraction{}, err
	}
	return reduce(negative, p, q, name)
}

// BestFraction gives the fraction nearest to the double x with a denominator
// of at most maxDenominator. For example BestFraction(math.Pi, 10) is 22/7.
func BestFraction(x float64, maxDenominator uint64) (Fraction, error) {
	f, err := FloatToFractionExact(x)
	if err != nil {
		return Fraction{}, err
	}
	return BestFractionExact(f.Num, f.Den, maxDenominator)
}

// BestFractionText is BestFraction for the exact value of a decimal text.
func BestFractionText(text string, maxDenominator uint64) (Fraction, error) {
	f, err := DecimalTextToFraction(text)
	if err != nil {
		return Fraction{}, err
	}
	return BestFractionExact(f.Num, f.Den, maxDenominator)
}

func nearestScaled(x float64, denominator uint64) (bool, *big.Int, error) {
	const name = "nearest_fraction_of"
	if denominator < 1 {
		return false, nil, errDenominator()
	}
	negative, m, e, err := decompose(x)
	if err != nil {
		return false, nil, err
	}
	product := new(big.Int).SetUint64(m)
	product.Mul(product, new(big.Int).SetUint64(denominator))
	if e >= 0 {
		if product.BitLen()+e >= 128 {
			return false, nil, overflowOf(name)
		}
		return negative, product.Lsh(product, uint(e)), nil
	}
	down := uint(-e)
	if down >= 128 {
		return negative, new(big.Int), nil
	}
	quotient := new(big.Int).Rsh(product, down)
	rest := new(big.Int).And(product, new(big.Int).Sub(new(big.Int).Lsh(bigOne, down), bigOne))
	half := new(big.Int).Lsh(bigOne, down-1)
	c := rest.Cmp(half)
	if c > 0 || (c == 0 && quotient.Bit(0) == 1) {
		quotient.Add(quotient, bigOne)
	}
	return negative, quotient, nil
}

// NearestFractionOf rounds x to a multiple of 1/denominator (ties to even)
// and gives the whole part, the reduced remainder and its denominator. The
// numerator has the sign of x, so -0.3 with 16 gives 0, -5, 16.
func NearestFractionOf(x float64, denominator uint64) (Mixed, error) {
	const name = "nearest_fraction_of"
	negative, units, err := nearestScaled(x, denominator)
	if err != nil {
		return Mixed{}, err
	}
	d := new(big.Int).SetUint64(denominator)
	q, r := new(big.Int).QuoRem(units, d, new(big.Int))
	rest, err := reduce(false, r, d, name)
	if err != nil {
		return Mixed{}, err
	}
	whole, err := signed(negative, q, name)
	if err != nil {
		return Mixed{}, err
	}
	num := rest.Num
	if negative {
		num = new(big.Int).Neg(num)
	}
	return Mixed{Whole: whole, Num: num, Den: rest.Den}, nil
}

// toFloat64 adds four 32-bit chunks as the Rust code does.
func toFloat64(v *big.Int) float64 {
	sum := 0.0
	mask := big.NewInt(0xFFFF_FFFF)
	for _, shift := range []uint{96, 64, 32, 0} {
		chunk := new(big.Int).And(new(big.Int).Rsh(v, shift), mask)
		sum = sum*4294967296.0 + float64(chunk.Uint64())
	}
	return sum
}

// NearestFractionError gives x minus its nearest multiple of 1/denominator.
func NearestFractionError(x float64, denominator uint64) (float64, error) {
	negative, units, err := nearestScaled(x, denominator)
	if err != nil {
		return 0, err
	}
	// The error is computed exactly with big.Rat and rounded once to the nearest float64, so a
	// difference far below one unit in the last place of x is still correct.
	signed := new(big.Int).Set(units)
	if negative {
		signed.Neg(signed)
	}
	fraction := new(big.Rat).SetFrac(signed, new(big.Int).SetUint64(denominator))
	// SetFloat64 is nil only for NaN or infinity, and nearestScaled has already rejected those.
	exact := new(big.Rat).SetFloat64(x)
	if exact == nil {
		return 0, nil
	}
	value, _ := new(big.Rat).Sub(exact, fraction).Float64()
	return value, nil
}

func fractionText(n, d *big.Int) string { return n.String() + "/" + d.String() }

// WriteMixed writes num/den as a mixed number such as "2 5/16", "-3/4" or "5".
func WriteMixed(num, den *big.Int) (string, error) {
	if err := checkI(num); err != nil {
		return "", err
	}
	if err := checkU(den); err != nil {
		return "", err
	}
	r, err := reduce(false, new(big.Int).Abs(num), den, "write_mixed")
	if err != nil {
		return "", err
	}
	n, d := r.Num, r.Den
	whole, rest := new(big.Int).QuoRem(n, d, new(big.Int))
	var sb strings.Builder
	if num.Sign() < 0 {
		sb.WriteString("-")
	}
	if rest.Sign() == 0 || n.Cmp(d) >= 0 {
		sb.WriteString(whole.String())
	}
	if rest.Sign() != 0 {
		if n.Cmp(d) >= 0 {
			sb.WriteString(" ")
		}
		sb.WriteString(fractionText(rest, d))
	}
	return sb.String(), nil
}

// WriteFraction writes num/den in lowest terms as "n/d", for example "-5/2".
func WriteFraction(num, den *big.Int) (string, error) {
	if err := checkI(num); err != nil {
		return "", err
	}
	if err := checkU(den); err != nil {
		return "", err
	}
	r, err := reduce(false, new(big.Int).Abs(num), den, "write_fraction")
	if err != nil {
		return "", err
	}
	text := fractionText(r.Num, r.Den)
	if num.Sign() < 0 {
		text = "-" + text
	}
	return text, nil
}

var vulgar = map[rune][2]int64{
	'¼': {1, 4}, '½': {1, 2}, '¾': {3, 4}, '⅐': {1, 7},
	'⅑': {1, 9}, '⅒': {1, 10}, '⅓': {1, 3}, '⅔': {2, 3},
	'⅕': {1, 5}, '⅖': {2, 5}, '⅗': {3, 5}, '⅘': {4, 5},
	'⅙': {1, 6}, '⅚': {5, 6}, '⅛': {1, 8}, '⅜': {3, 8},
	'⅝': {5, 8}, '⅞': {7, 8},
}

func numberOf(text string) (*big.Int, error) {
	if text == "" || !digitsOnly(text) {
		return nil, errText()
	}
	v, _ := new(big.Int).SetString(text, 10)
	if !fitsU(v) {
		return nil, overflowOf("parse_fraction")
	}
	return v, nil
}

func fractionPart(text string) (n, d *big.Int, err error) {
	if r := []rune(text); len(r) == 1 {
		if f, ok := vulgar[r[0]]; ok {
			return big.NewInt(f[0]), big.NewInt(f[1]), nil
		}
	}
	top, bottom, ok := strings.Cut(text, "/")
	if !ok {
		return nil, nil, errText()
	}
	if d, err = numberOf(bottom); err != nil {
		return nil, nil, err
	}
	if d.Sign() == 0 {
		return nil, nil, errDenZero()
	}
	if n, err = numberOf(top); err != nil {
		return nil, nil, err
	}
	return n, d, nil
}

// ParseFraction reads "3/4", "-2 5/16", "2½" and
// whole numbers such as "7". It gives the value in lowest terms.
func ParseFraction(text string) (Fraction, error) {
	const name = "parse_fraction"
	negative, body := splitSign(text)
	split := 0
	for split < len(body) && body[split] >= '0' && body[split] <= '9' {
		split++
	}
	whole, rest := body[:split], body[split:]
	var w, n, d *big.Int
	var err error
	switch {
	case rest == "":
		if w, err = numberOf(whole); err == nil {
			n, d = new(big.Int), big.NewInt(1)
		}
	case whole == "":
		w = new(big.Int)
		n, d, err = fractionPart(rest)
	case rest[0] == '/':
		w = new(big.Int)
		n, d, err = fractionPart(body)
	default:
		if w, err = numberOf(whole); err == nil {
			n, d, err = fractionPart(strings.TrimPrefix(rest, " "))
		}
	}
	if err != nil {
		return Fraction{}, err
	}
	top := new(big.Int).Mul(w, d)
	top.Add(top, n)
	if !fitsU(top) {
		return Fraction{}, overflowOf(name)
	}
	return reduce(negative, top, d, name)
}

func factors(den *big.Int) (twos, fives uint, ok bool) {
	if den.Sign() == 0 {
		return 0, 0, false
	}
	twos = den.TrailingZeroBits()
	d := new(big.Int).Rsh(den, twos)
	five := big.NewInt(5)
	q, r := new(big.Int), new(big.Int)
	for {
		q.QuoRem(d, five, r)
		if r.Sign() != 0 {
			break
		}
		d.Set(q)
		fives++
	}
	return twos, fives, d.Cmp(bigOne) == 0
}

// IsTerminatingDecimal reports whether 1/den has a finite decimal form, that
// is whether den is above zero and has only the prime factors 2 and 5.
func IsTerminatingDecimal(den *big.Int) bool {
	if checkU(den) != nil {
		return false
	}
	_, _, ok := factors(den)
	return ok
}

// DecimalDigitsNeeded gives the number of decimal places of 1/den, or
// ErrInvalidInput when den is zero or has a prime factor other than 2 and 5.
func DecimalDigitsNeeded(den *big.Int) (uint, error) {
	if err := checkU(den); err != nil {
		return 0, err
	}
	if den.Sign() == 0 {
		return 0, errDenZero()
	}
	twos, fives, ok := factors(den)
	if !ok {
		return 0, invalid("den", "must have only the prime factors 2 and 5")
	}
	return max(twos, fives), nil
}

func roundUp(digits []int) bool {
	for i := len(digits) - 1; i >= 0; i-- {
		if digits[i] == 9 {
			digits[i] = 0
		} else {
			digits[i]++
			return false
		}
	}
	return true
}

// decimalPlaces gives the whole part, the decimal digits before rounding,
// whether the digits are exact and whether the last digit rounds up.
func decimalPlaces(num, den *big.Int, digits int, rounding Rounding) (whole *big.Int, places []int, exact, up bool, err error) {
	const name = "fraction_to_decimal_text"
	whole, rest := new(big.Int).QuoRem(new(big.Int).Abs(num), den, new(big.Int))
	places = make([]int, digits)
	for i := range places {
		rest.Mul(rest, bigTen)
		if !fitsU(rest) {
			return nil, nil, false, false, overflowOf(name)
		}
		q, r := new(big.Int).QuoRem(rest, den, new(big.Int))
		places[i] = int(q.Int64())
		rest = r
	}
	twice := new(big.Int).Lsh(rest, 1)
	if !fitsU(twice) {
		return nil, nil, false, false, overflowOf(name)
	}
	lastOdd := whole.Bit(0) == 1
	if digits > 0 {
		lastOdd = places[digits-1]%2 == 1
	}
	c := twice.Cmp(den)
	switch rounding {
	case HalfUp:
		up = c >= 0
	case HalfEven:
		up = c > 0 || (c == 0 && lastOdd)
	case TowardZero:
	}
	return whole, places, rest.Sign() == 0, up, nil
}

// FractionToDecimalText writes num/den with the given number of decimal
// places (0 to 100) and rounding rule. The bool is true when the text is the
// exact value. A result that rounds to zero has no sign.
func FractionToDecimalText(num, den *big.Int, digits int, rounding Rounding) (string, bool, error) {
	const name = "fraction_to_decimal_text"
	if err := checkI(num); err != nil {
		return "", false, err
	}
	if err := checkU(den); err != nil {
		return "", false, err
	}
	if den.Sign() == 0 {
		return "", false, errDenZero()
	}
	if digits < 0 || digits > 100 {
		return "", false, invalid("digits", "must be at most 100")
	}
	if rounding != HalfEven && rounding != HalfUp && rounding != TowardZero {
		return "", false, invalid("rounding", "must be half-even, half-up or toward-zero")
	}
	whole, places, exact, up, err := decimalPlaces(num, den, digits, rounding)
	if err != nil {
		return "", false, err
	}
	if up && roundUp(places) {
		whole.Add(whole, bigOne)
		if !fitsU(whole) {
			return "", false, overflowOf(name)
		}
	}
	var sb strings.Builder
	nonZero := whole.Sign() != 0
	for _, p := range places {
		nonZero = nonZero || p != 0
	}
	if num.Sign() < 0 && nonZero {
		sb.WriteString("-")
	}
	sb.WriteString(whole.String())
	if digits > 0 {
		sb.WriteString(".")
		for _, p := range places {
			sb.WriteByte("0123456789"[p])
		}
	}
	return sb.String(), exact, nil
}

// WriteFeetInches writes a length in inches as feet, inches and a fraction
// of an inch with the given denominator, for example 23.99 with 16 gives
// `2' 0"`.
func WriteFeetInches(totalInches float64, denominator uint64) (string, error) {
	m, err := NearestFractionOf(totalInches, denominator)
	if err != nil {
		return "", err
	}
	whole := new(big.Int).Abs(m.Whole)
	var sb strings.Builder
	if totalInches < 0 && (whole.Sign() != 0 || m.Num.Sign() != 0) {
		sb.WriteString("-")
	}
	feet, inches := new(big.Int).QuoRem(whole, big.NewInt(12), new(big.Int))
	if feet.Sign() != 0 {
		sb.WriteString(feet.String() + "' ")
	}
	sb.WriteString(inches.String())
	if m.Num.Sign() != 0 {
		sb.WriteString(" " + fractionText(new(big.Int).Abs(m.Num), m.Den))
	}
	sb.WriteString("\"")
	return sb.String(), nil
}
