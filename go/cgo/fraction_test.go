//go:build cgo

package numconvcgo

import (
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
