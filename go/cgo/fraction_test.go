//go:build cgo

package numconvcgo

import (
	"errors"
	"fmt"
	"math"
	"math/big"
	"strconv"
	"strings"
	"testing"

	numconv "ricemath.com/numconv"
	"ricemath.com/numconv/internal/fixture"
)

func fractionTextResult(f Fraction, err error) (string, error) {
	if err != nil {
		return "", err
	}
	return f.Num.String() + "/" + f.Den.String(), nil
}

func fractionTextCall(fn func(string) (Fraction, error)) call {
	return func(a []string) (string, error) { return fractionTextResult(fn(a[0])) }
}

func fixtureFloat(s string) float64 {
	x, err := strconv.ParseFloat(s, 64)
	if err != nil {
		panic(err)
	}
	return x
}

func fixtureUint(s string) uint64 {
	x, err := strconv.ParseUint(s, 10, 64)
	if err != nil {
		panic(err)
	}
	return x
}

func fractionFloatCall(fn func(float64) (Fraction, error)) call {
	return func(a []string) (string, error) { return fractionTextResult(fn(fixtureFloat(a[0]))) }
}

func bestFloatCall(fn func(float64, uint64) (Fraction, error)) call {
	return func(a []string) (string, error) {
		return fractionTextResult(fn(fixtureFloat(a[0]), fixtureUint(a[1])))
	}
}

func bestTextCall(fn func(string, uint64) (Fraction, error)) call {
	return func(a []string) (string, error) { return fractionTextResult(fn(a[0], fixtureUint(a[1]))) }
}

func mixedCall(fn func(float64, uint64) (Mixed, error)) call {
	return func(a []string) (string, error) {
		m, err := fn(fixtureFloat(a[0]), fixtureUint(a[1]))
		return fmt.Sprintf("%s,%s,%s", m.Whole, m.Num, m.Den), err
	}
}

func nearestErrorCall(fn func(float64, uint64) (float64, error)) call {
	return func(a []string) (string, error) {
		x, err := fn(fixtureFloat(a[0]), fixtureUint(a[1]))
		return strconv.FormatFloat(x, 'g', -1, 64), err
	}
}

func fractionWriterCall(fn func(*big.Int, *big.Int) (string, error)) call {
	return func(a []string) (string, error) { return fn(bigOf(a[0]), bigOf(a[1])) }
}

func terminatingCall(fn func(*big.Int) bool) call {
	return func(a []string) (string, error) { return strconv.FormatBool(fn(bigOf(a[0]))), nil }
}

func digitsCall(fn func(*big.Int) (uint, error)) call {
	return func(a []string) (string, error) {
		n, err := fn(bigOf(a[0]))
		return strconv.FormatUint(uint64(n), 10), err
	}
}

func decimalCall(fn func(*big.Int, *big.Int, int, Rounding) (string, bool, error)) call {
	return func(a []string) (string, error) {
		modes := map[string]Rounding{"half-even": HalfEven, "half-up": HalfUp, "toward-zero": TowardZero}
		mode, ok := modes[a[3]]
		if !ok {
			return "", fmt.Errorf("unknown fixture rounding %q", a[3])
		}
		digits, err := strconv.Atoi(a[2])
		if err != nil {
			return "", err
		}
		s, exact, err := fn(bigOf(a[0]), bigOf(a[1]), digits, mode)
		return s + ";" + strconv.FormatBool(exact), err
	}
}

func feetCall(fn func(float64, uint64) (string, error)) call {
	return func(a []string) (string, error) { return fn(fixtureFloat(a[0]), fixtureUint(a[1])) }
}

func fractionCalls() map[string][2]call {
	return map[string][2]call{
		"decimal_text_to_fraction": {fractionTextCall(numconv.DecimalTextToFraction), fractionTextCall(DecimalTextToFraction)},
		"float_to_fraction_exact":  {fractionFloatCall(numconv.FloatToFractionExact), fractionFloatCall(FloatToFractionExact)},
		"best_fraction":            {bestFloatCall(numconv.BestFraction), bestFloatCall(BestFraction)},
		"best_fraction_text":       {bestTextCall(numconv.BestFractionText), bestTextCall(BestFractionText)},
		"nearest_fraction_of":      {mixedCall(numconv.NearestFractionOf), mixedCall(NearestFractionOf)},
		"nearest_fraction_error":   {nearestErrorCall(numconv.NearestFractionError), nearestErrorCall(NearestFractionError)},
		"write_mixed":              {fractionWriterCall(numconv.WriteMixed), fractionWriterCall(WriteMixed)},
		"parse_fraction":           {fractionTextCall(numconv.ParseFraction), fractionTextCall(ParseFraction)},
		"is_terminating_decimal":   {terminatingCall(numconv.IsTerminatingDecimal), terminatingCall(IsTerminatingDecimal)},
		"decimal_digits_needed":    {digitsCall(numconv.DecimalDigitsNeeded), digitsCall(DecimalDigitsNeeded)},
		"fraction_to_decimal_text": {decimalCall(numconv.FractionToDecimalText), decimalCall(FractionToDecimalText)},
		"write_feet_inches":        {feetCall(numconv.WriteFeetInches), feetCall(WriteFeetInches)},
	}
}

func checkFractionFixture(t *testing.T, row []string, gv, cv string) {
	t.Helper()
	want := row[3]
	switch row[0] {
	case "fraction_to_decimal_text":
		want += ";" + strconv.FormatBool(row[4] == "exact")
	case "nearest_fraction_error":
		// This fixture stores decimal approximations. Both implementations must
		// still give identical text; only the oracle comparison uses a tolerance.
		g, w := fixtureFloat(gv), fixtureFloat(want)
		x := fixtureFloat(strings.Split(row[1], ";")[0])
		if math.Abs(g-w) > 1e-15*math.Abs(x)+1e-300 {
			t.Errorf("got %s, oracle %s", gv, want)
		}
		return
	case "best_fraction":
		for _, option := range strings.Split(want, "|") {
			if gv == option {
				return
			}
		}
	}
	if gv != want || cv != want {
		t.Errorf("Go %q, cgo %q, oracle %q", gv, cv, want)
	}
}

// TestFractionFixtureReplay replays every row and compares exact output text
// and error kinds against pure Go, then checks the independent oracle.
func TestFractionFixtureReplay(t *testing.T) {
	tab, err := fixture.Read("../../tests/fixtures/fraction.tsv")
	if err != nil {
		t.Fatal(err)
	}
	calls := fractionCalls()
	seen := make(map[string]bool)
	for i, row := range tab.Rows {
		t.Run(fmt.Sprintf("%s/%d", row[0], i), func(t *testing.T) {
			pair, ok := calls[row[0]]
			if !ok {
				t.Fatalf("fixture function %q has no replay", row[0])
			}
			seen[row[0]] = true
			args := strings.Split(row[1], ";")
			gv, gerr := pair[0](args)
			cv, cerr := pair[1](args)
			if kindOf(gerr) != kindOf(cerr) || kindOf(cerr) != row[2] {
				t.Fatalf("%v: Go %v, cgo %v, oracle error %q", args, gerr, cerr, row[2])
			}
			if gerr == nil {
				if gv != cv {
					t.Errorf("%v: Go %q, cgo %q", args, gv, cv)
				}
				checkFractionFixture(t, row, gv, cv)
			}
		})
	}
	if len(seen) != len(calls) {
		t.Fatalf("replayed %d functions, want %d", len(seen), len(calls))
	}
	t.Logf("replayed all %d fraction fixture rows", len(tab.Rows))
}

// TestFractionIntegerBoundaries checks both 128-bit limbs, input validation,
// and the two functions that have no direct rows in fraction.tsv.
func TestFractionIntegerBoundaries(t *testing.T) {
	one := big.NewInt(1)
	for _, n := range []*big.Int{minI128, maxI128, big.NewInt(0), big.NewInt(-5)} {
		for _, d := range []*big.Int{one, maxU128, new(big.Int).Lsh(one, 100)} {
			g, ge := fractionTextResult(numconv.BestFractionExact(n, d, 17))
			c, ce := fractionTextResult(BestFractionExact(n, d, 17))
			if g != c || kindOf(ge) != kindOf(ce) {
				t.Errorf("best exact %s/%s: Go %s %v, cgo %s %v", n, d, g, ge, c, ce)
			}
			gs, ge := numconv.WriteFraction(n, d)
			cs, ce := WriteFraction(n, d)
			if gs != cs || kindOf(ge) != kindOf(ce) {
				t.Errorf("write fraction %s/%s: Go %s %v, cgo %s %v", n, d, gs, ge, cs, ce)
			}
		}
	}
	for _, text := range []string{minI128.String(), maxI128.String()} {
		g, ge := fractionTextResult(numconv.DecimalTextToFraction(text))
		c, ce := fractionTextResult(DecimalTextToFraction(text))
		if g != c || kindOf(ge) != kindOf(ce) {
			t.Errorf("decimal %s: Go %s %v, cgo %s %v", text, g, ge, c, ce)
		}
	}
	for _, d := range []*big.Int{nil, big.NewInt(-1), new(big.Int), new(big.Int).Add(maxU128, one)} {
		if IsTerminatingDecimal(d) != numconv.IsTerminatingDecimal(d) {
			t.Errorf("terminating %v", d)
		}
		checkFractionError(t, second(numconv.DecimalDigitsNeeded(d)), second(DecimalDigitsNeeded(d)))
		checkFractionError(t, second(numconv.WriteMixed(one, d)), second(WriteMixed(one, d)))
		checkFractionError(t, second(numconv.WriteFraction(one, d)), second(WriteFraction(one, d)))
		checkFractionError(t, second(numconv.BestFractionExact(one, d, 2)), second(BestFractionExact(one, d, 2)))
	}
	for _, n := range []*big.Int{nil, new(big.Int).Sub(minI128, one), new(big.Int).Add(maxI128, one)} {
		checkFractionError(t, second(numconv.WriteMixed(n, one)), second(WriteMixed(n, one)))
		checkFractionError(t, second(numconv.WriteFraction(n, one)), second(WriteFraction(n, one)))
		checkFractionError(t, second(numconv.BestFractionExact(n, one, 2)), second(BestFractionExact(n, one, 2)))
	}
}

func checkFractionError(t *testing.T, goErr, cgoErr error) {
	t.Helper()
	if goErr == nil || kindOf(goErr) != kindOf(cgoErr) {
		t.Fatalf("Go %v, cgo %v: expected equal error kinds", goErr, cgoErr)
	}
	var gi, ci *numconv.InvalidInputError
	if errors.As(goErr, &gi) && (!errors.As(cgoErr, &ci) || gi.Name != ci.Name) {
		t.Errorf("Go %v, cgo %v: argument names differ", goErr, cgoErr)
	}
}

func TestFractionInvalidInputs(t *testing.T) {
	for _, text := range []string{"", "1e", "abc", "1e40", "1e-40"} {
		checkFractionError(t, second(numconv.DecimalTextToFraction(text)), second(DecimalTextToFraction(text)))
		checkFractionError(t, second(numconv.BestFractionText(text, 2)), second(BestFractionText(text, 2)))
	}
	for _, x := range []float64{math.NaN(), math.Inf(1), math.Inf(-1), 1e300, 1e-300} {
		checkFractionError(t, second(numconv.FloatToFractionExact(x)), second(FloatToFractionExact(x)))
		checkFractionError(t, second(numconv.BestFraction(x, 2)), second(BestFraction(x, 2)))
	}
	for _, x := range []float64{math.NaN(), math.Inf(1), math.Inf(-1), 1e300} {
		checkFractionError(t, second(numconv.NearestFractionOf(x, 2)), second(NearestFractionOf(x, 2)))
		checkFractionError(t, second(numconv.NearestFractionError(x, 2)), second(NearestFractionError(x, 2)))
		checkFractionError(t, second(numconv.WriteFeetInches(x, 2)), second(WriteFeetInches(x, 2)))
	}
	checkFractionError(t, second(numconv.BestFraction(0.5, 0)), second(BestFraction(0.5, 0)))
	checkFractionError(t, second(numconv.BestFractionText("0.5", 0)), second(BestFractionText("0.5", 0)))
	checkFractionError(t, second(numconv.BestFractionExact(nil, nil, 0)), second(BestFractionExact(nil, nil, 0)))
	checkFractionError(t, second(numconv.NearestFractionOf(0.5, 0)), second(NearestFractionOf(0.5, 0)))
	checkFractionError(t, second(numconv.NearestFractionError(0.5, 0)), second(NearestFractionError(0.5, 0)))
	checkFractionError(t, second(numconv.WriteFeetInches(0.5, 0)), second(WriteFeetInches(0.5, 0)))
}

func TestFractionDecimalValidation(t *testing.T) {
	one := big.NewInt(1)
	cases := []struct {
		num, den *big.Int
		digits   int
		mode     Rounding
	}{
		{nil, one, 2, HalfEven},
		{one, nil, 2, HalfEven},
		{one, new(big.Int), -1, Rounding(-1)},
		{one, one, -1, HalfEven},
		{one, one, 101, HalfEven},
		{one, one, int(^uint(0) >> 1), HalfEven},
		{one, one, 2, Rounding(-1)},
		{one, one, 2, Rounding(3)},
	}
	for _, c := range cases {
		_, _, ge := numconv.FractionToDecimalText(c.num, c.den, c.digits, c.mode)
		_, _, ce := FractionToDecimalText(c.num, c.den, c.digits, c.mode)
		checkFractionError(t, ge, ce)
	}
	g, gx, ge := numconv.FractionToDecimalText(maxI128, one, 100, HalfEven)
	c, cx, ce := FractionToDecimalText(maxI128, one, 100, HalfEven)
	if g != c || gx != cx || ge != nil || ce != nil {
		t.Errorf("maximum decimal output: Go %q %v %v, cgo %q %v %v", g, gx, ge, c, cx, ce)
	}
}
