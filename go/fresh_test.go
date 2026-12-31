package numconv

import (
	"fmt"
	"math"
	"os"
	"strconv"
	"strings"
	"testing"
)

// TestFreshOracleRows checks all public functions against independent fresh rows.
func TestFreshOracleRows(t *testing.T) {
	data, err := os.ReadFile("../tests/sverif/generated/fresh_points.tsv")
	if err != nil {
		t.Fatal(err)
	}
	names := strings.Fields("roman_text cardinal ordinal ordinal_number radix negative_radix balanced_ternary decimal_text_to_fraction float_to_fraction_exact best_fraction best_fraction_exact best_fraction_text nearest_fraction_of nearest_fraction_error write_mixed write_fraction parse_fraction is_terminating_decimal decimal_digits_needed fraction_to_decimal_text write_feet_inches")
	counts := make(map[string]int)
	for _, line := range strings.Split(strings.TrimSpace(string(data)), "\n")[2:] {
		c := strings.Split(line, "\t")
		if len(c) != 4 {
			t.Fatalf("bad fresh row: %q", line)
		}
		a := strings.Split(c[1], ";")
		t.Run(c[0]+"/"+c[1], func(t *testing.T) {
			if c[0] == "nearest_fraction_error" {
				got, err := NearestFractionError(freshFloat(t, a[0]), freshUint(t, a[1]))
				want := freshFloat(t, c[2])
				// One binary64 ulp in the reference binade, including subnormals.
				binade := math.Float64frombits(math.Float64bits(want) & (0x7ff << 52))
				ulp := math.Max(binade*0x1p-52, math.SmallestNonzeroFloat64)
				if err != nil || math.IsNaN(got) || math.IsInf(got, 0) || math.Abs(got-want) > ulp {
					t.Fatalf("got %g, %v; want %g", got, err, want)
				}
			} else {
				got, err := freshResult(t, c[0], a, c[2])
				matches := got == c[2]
				if strings.HasPrefix(c[0], "best_fraction") {
					for _, alternative := range strings.Split(c[2], "|") {
						matches = matches || got == alternative
					}
				}
				if err != nil || !matches {
					t.Fatalf("got %q, %v; want %q", got, err, c[2])
				}
			}
		})
		counts[c[0]]++
	}
	if len(counts) != len(names) {
		t.Fatalf("unexpected function groups: %v", counts)
	}
	for _, name := range names {
		if counts[name] < 50 {
			t.Errorf("%s: %d fresh rows; need 50", name, counts[name])
		}
	}
}

func freshUint(t *testing.T, text string) uint64 {
	t.Helper()
	v, err := strconv.ParseUint(text, 10, 64)
	if err != nil {
		t.Fatal(err)
	}
	return v
}

func freshFloat(t *testing.T, text string) float64 {
	t.Helper()
	v, err := strconv.ParseFloat(text, 64)
	if err != nil {
		t.Fatal(err)
	}
	return v
}

func freshResult(t *testing.T, name string, a []string, want string) (string, error) {
	t.Helper()
	switch name {
	case "roman_text":
		return freshRoman(t, a[0])
	case "cardinal", "ordinal", "ordinal_number", "radix", "negative_radix", "balanced_ternary":
		return freshWords(t, name, a, want)
	case "write_mixed":
		return WriteMixed(fbig(t, a[0]), fbig(t, a[1]))
	case "write_fraction":
		return WriteFraction(fbig(t, a[0]), fbig(t, a[1]))
	case "is_terminating_decimal":
		return strconv.FormatBool(IsTerminatingDecimal(fbig(t, a[0]))), nil
	case "decimal_digits_needed":
		v, err := DecimalDigitsNeeded(fbig(t, a[0]))
		return strconv.FormatUint(uint64(v), 10), err
	case "fraction_to_decimal_text":
		modes := map[string]Rounding{"half-even": HalfEven, "half-up": HalfUp, "toward-zero": TowardZero}
		mode, ok := modes[a[3]]
		if !ok {
			t.Fatalf("unknown rounding %q", a[3])
		}
		digits, err := strconv.Atoi(a[2])
		if err != nil {
			t.Fatal(err)
		}
		v, exact, err := FractionToDecimalText(fbig(t, a[0]), fbig(t, a[1]), digits, mode)
		flag := "inexact"
		if exact {
			flag = "exact"
		}
		return v + "|" + flag, err
	case "nearest_fraction_of":
		v, err := NearestFractionOf(freshFloat(t, a[0]), freshUint(t, a[1]))
		if err != nil {
			return "", err
		}
		return fmt.Sprintf("%s,%s,%s", v.Whole, v.Num, v.Den), nil
	case "write_feet_inches":
		return WriteFeetInches(freshFloat(t, a[0]), freshUint(t, a[1]))
	default:
		return freshFraction(t, name, a)
	}
}

func freshWords(t *testing.T, name string, a []string, want string) (string, error) {
	t.Helper()
	n := fbig(t, a[0])
	out := make([]byte, 2048)
	switch name {
	case "ordinal":
		return WriteOrdinal(n, out)
	case "ordinal_number":
		return WriteOrdinalNumber(n, out)
	}
	var text string
	var err error
	var parsed string
	switch name {
	case "cardinal":
		text, err = WriteCardinal(n, out)
		v, e := ParseCardinal(want)
		if e != nil {
			t.Fatal(e)
		}
		parsed = v.String()
	case "balanced_ternary":
		text, err = WriteBalancedTernary(n, out)
		v, e := ParseBalancedTernary(want)
		if e != nil {
			t.Fatal(e)
		}
		parsed = v.String()
	default:
		base, e := strconv.ParseUint(a[1], 10, 32)
		if e != nil {
			t.Fatal(e)
		}
		if name == "radix" {
			text, err = WriteRadix(n, uint32(base), out)
			v, e := ParseRadix(want, uint32(base))
			if e != nil {
				t.Fatal(e)
			}
			parsed = v.String()
		} else {
			text, err = WriteNegativeRadix(n, uint32(base), out)
			v, e := ParseNegativeRadix(want, uint32(base))
			if e != nil {
				t.Fatal(e)
			}
			parsed = v.String()
		}
	}
	if parsed != a[0] {
		t.Fatalf("parser: %s != %s", parsed, a[0])
	}
	return text, err
}

func freshFraction(t *testing.T, name string, a []string) (string, error) {
	t.Helper()
	var f Fraction
	var err error
	switch name {
	case "decimal_text_to_fraction":
		f, err = DecimalTextToFraction(a[0])
	case "float_to_fraction_exact":
		f, err = FloatToFractionExact(freshFloat(t, a[0]))
	case "best_fraction":
		f, err = BestFraction(freshFloat(t, a[0]), freshUint(t, a[1]))
	case "best_fraction_exact":
		f, err = BestFractionExact(fbig(t, a[0]), fbig(t, a[1]), freshUint(t, a[2]))
	case "best_fraction_text":
		f, err = BestFractionText(a[0], freshUint(t, a[1]))
	case "parse_fraction":
		f, err = ParseFraction(a[0])
	default:
		t.Fatalf("unknown function %q", name)
	}
	if err != nil {
		return "", err
	}
	return fshow(f), nil
}

func freshRoman(t *testing.T, text string) (string, error) {
	t.Helper()
		n, err := ParseRoman(text)
		if err != nil {
			return "", err
		}
		var out strings.Builder
		if err := WriteRoman(n, &out); err != nil {
			return "", err
		}
		if out.String() != text {
			t.Fatalf("Roman writer: %q != %q", out.String(), text)
		}
		return strconv.Itoa(int(n)), nil
}
