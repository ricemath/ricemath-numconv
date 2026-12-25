package numconv

import (
	"errors"
	"fmt"
	"math"
	"math/big"
	"strconv"
	"strings"
	"testing"

	"ricemath.com/numconv/internal/fixture"
)

type fracRow struct {
	args                  []string
	errKind, value, scale string
}

func fracRows(t *testing.T, function string) []fracRow {
	t.Helper()
	tab, err := fixture.Read("../tests/fixtures/fraction.tsv")
	if err != nil {
		t.Fatal(err)
	}
	var out []fracRow
	for _, c := range tab.Rows {
		if c[0] == function {
			out = append(out, fracRow{strings.Split(c[1], ";"), c[2], c[3], c[4]})
		}
	}
	if len(out) == 0 {
		t.Fatalf("no fixture rows for %s", function)
	}
	return out
}

func fbig(t *testing.T, s string) *big.Int {
	t.Helper()
	v, ok := new(big.Int).SetString(s, 10)
	if !ok {
		t.Fatalf("bad integer %q", s)
	}
	return v
}

func fshow(f Fraction) string { return f.Num.String() + "/" + f.Den.String() }

func TestFractionDecimalTextAndDoubles(t *testing.T) {
	for _, r := range fracRows(t, "decimal_text_to_fraction") {
		f, err := DecimalTextToFraction(r.args[0])
		if err != nil || fshow(f) != r.value {
			t.Errorf("%q: %v %v want %s", r.args[0], f, err, r.value)
		}
	}
	for _, r := range fracRows(t, "float_to_fraction_exact") {
		x, _ := strconv.ParseFloat(r.args[0], 64)
		f, err := FloatToFractionExact(x)
		if err != nil || fshow(f) != r.value {
			t.Errorf("%s: %v %v want %s", r.args[0], f, err, r.value)
		}
	}
}

func TestFractionBest(t *testing.T) {
	for _, r := range fracRows(t, "best_fraction") {
		x, _ := strconv.ParseFloat(r.args[0], 64)
		limit, _ := strconv.ParseUint(r.args[1], 10, 64)
		f, err := BestFraction(x, limit)
		if err != nil {
			t.Fatalf("%s: %v", r.args[0], err)
		}
		ok := false
		for _, v := range strings.Split(r.value, "|") {
			ok = ok || v == fshow(f)
		}
		if !ok {
			t.Errorf("%s %d: %s not in %s", r.args[0], limit, fshow(f), r.value)
		}
	}
	for _, r := range fracRows(t, "best_fraction_text") {
		limit, _ := strconv.ParseUint(r.args[1], 10, 64)
		f, err := BestFractionText(r.args[0], limit)
		if err != nil || fshow(f) != r.value {
			t.Errorf("%s: %v %v want %s", r.args[0], f, err, r.value)
		}
	}
	if f, _ := BestFraction(0.5, 1); fshow(f) != "0/1" {
		t.Errorf("tie: %s", fshow(f))
	}
	if f, _ := BestFraction(math.Pi, 10); fshow(f) != "22/7" {
		t.Errorf("pi: %s", fshow(f))
	}
}

func TestFractionNearestAndFeet(t *testing.T) {
	for _, r := range fracRows(t, "nearest_fraction_of") {
		x, _ := strconv.ParseFloat(r.args[0], 64)
		d, _ := strconv.ParseUint(r.args[1], 10, 64)
		m, err := NearestFractionOf(x, d)
		got := fmt.Sprintf("%s,%s,%s", m.Whole, m.Num, m.Den)
		if err != nil || got != r.value {
			t.Errorf("%s %d: %s %v want %s", r.args[0], d, got, err, r.value)
		}
	}
	for _, r := range fracRows(t, "nearest_fraction_error") {
		x, _ := strconv.ParseFloat(r.args[0], 64)
		d, _ := strconv.ParseUint(r.args[1], 10, 64)
		want, _ := strconv.ParseFloat(r.value, 64)
		got, err := NearestFractionError(x, d)
		if err != nil || math.Abs(got-want) > 1e-15*math.Abs(x)+1e-300 {
			t.Errorf("%s: %v %v want %v", r.args[0], got, err, want)
		}
	}
	for _, r := range fracRows(t, "write_feet_inches") {
		x, _ := strconv.ParseFloat(r.args[0], 64)
		d, _ := strconv.ParseUint(r.args[1], 10, 64)
		got, err := WriteFeetInches(x, d)
		if err != nil || got != r.value {
			t.Errorf("%s: %q %v want %q", r.args[0], got, err, r.value)
		}
	}
}

func TestFractionDecimalTextOfFractions(t *testing.T) {
	modes := map[string]Rounding{"half-even": HalfEven, "half-up": HalfUp, "toward-zero": TowardZero}
	for _, r := range fracRows(t, "fraction_to_decimal_text") {
		digits, _ := strconv.Atoi(r.args[2])
		got, exact, err := FractionToDecimalText(fbig(t, r.args[0]), fbig(t, r.args[1]), digits, modes[r.args[3]])
		if err != nil || got != r.value || exact != (r.scale == "exact") {
			t.Errorf("%v: %q %v %v want %q %s", r.args, got, exact, err, r.value, r.scale)
		}
	}
}

func TestFractionWriteAndParse(t *testing.T) {
	for _, r := range fracRows(t, "write_mixed") {
		got, err := WriteMixed(fbig(t, r.args[0]), fbig(t, r.args[1]))
		if err != nil || got != r.value {
			t.Errorf("%v: %q %v want %q", r.args, got, err, r.value)
		}
	}
	for _, r := range fracRows(t, "parse_fraction") {
		f, err := ParseFraction(r.args[0])
		if r.errKind != "" {
			if err == nil {
				t.Errorf("%q: want an error", r.args[0])
			}
		} else if err != nil || fshow(f) != r.value {
			t.Errorf("%q: %v %v want %s", r.args[0], f, err, r.value)
		}
	}
	for _, c := range [][3]int64{{37, 16, 0}, {-5, 2, 0}, {-3, 4, 0}} {
		n, d := big.NewInt(c[0]), big.NewInt(c[1])
		for _, w := range []func(a, b *big.Int) (string, error){WriteMixed, WriteFraction} {
			s, _ := w(n, d)
			if f, err := ParseFraction(s); err != nil || fshow(f) != fmt.Sprintf("%d/%d", c[0], c[1]) {
				t.Errorf("round trip %q: %v %v", s, f, err)
			}
		}
	}
}

func TestFractionTerminating(t *testing.T) {
	for _, r := range fracRows(t, "is_terminating_decimal") {
		if IsTerminatingDecimal(fbig(t, r.args[0])) != (r.value == "true") {
			t.Errorf("%v", r.args)
		}
	}
	for _, r := range fracRows(t, "decimal_digits_needed") {
		got, err := DecimalDigitsNeeded(fbig(t, r.args[0]))
		if err != nil || strconv.Itoa(int(got)) != r.value {
			t.Errorf("%v: %d %v", r.args, got, err)
		}
	}
}

func TestFractionInvalidInput(t *testing.T) {
	one, zero := big.NewInt(1), big.NewInt(0)
	if _, err := BestFraction(0.5, 0); !errors.Is(err, ErrInvalidInput) {
		t.Errorf("max 0: %v", err)
	}
	if _, err := BestFraction(math.NaN(), 5); !errors.Is(err, ErrInvalidInput) {
		t.Errorf("NaN: %v", err)
	}
	if _, err := NearestFractionOf(1, 0); !errors.Is(err, ErrInvalidInput) {
		t.Errorf("den 0: %v", err)
	}
	if _, err := WriteMixed(one, zero); !errors.Is(err, ErrInvalidInput) {
		t.Errorf("write_mixed: %v", err)
	}
	if _, _, err := FractionToDecimalText(one, big.NewInt(3), 101, HalfUp); err == nil {
		t.Error("101 digits")
	}
	if _, err := DecimalDigitsNeeded(big.NewInt(3)); err == nil {
		t.Error("3")
	}
	for _, f := range []float64{1e300, 1e-300} {
		if _, err := FloatToFractionExact(f); !errors.Is(err, ErrOverflow) {
			t.Errorf("%v: %v", f, err)
		}
	}
	if _, err := DecimalTextToFraction("1e40"); !errors.Is(err, ErrOverflow) {
		t.Errorf("1e40: %v", err)
	}
	for _, bad := range []string{"", ".", "e5", "1e", "1.2.3", "abc", "--1", "1e+", " 1"} {
		if _, err := DecimalTextToFraction(bad); err == nil {
			t.Errorf("%q", bad)
		}
	}
	if s, _ := WriteFeetInches(23.99, 16); s != "2' 0\"" {
		t.Errorf("feet: %q", s)
	}
	if f, _ := ParseFraction("2½"); fshow(f) != "5/2" {
		t.Errorf("vulgar: %s", fshow(f))
	}
}
