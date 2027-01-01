//go:build cgo

package numconvcgo

import (
	"fmt"
	"math"
	"math/big"
	"os"
	"strconv"
	"strings"
	"testing"

	numconv "ricemath.com/numconv"
)

const freshTable = "../../tests/sverif/generated/fresh_points.tsv"

var freshGroups = strings.Fields("roman_text cardinal ordinal ordinal_number radix negative_radix balanced_ternary decimal_text_to_fraction float_to_fraction_exact best_fraction best_fraction_exact best_fraction_text nearest_fraction_of nearest_fraction_error write_mixed write_fraction parse_fraction is_terminating_decimal decimal_digits_needed fraction_to_decimal_text write_feet_inches")

func freshF(s string) (float64, error) { return strconv.ParseFloat(s, 64) }

func freshU(s string) (uint64, error) { return strconv.ParseUint(s, 10, 64) }

func freshBig(s string) (*big.Int, error) {
	v, ok := new(big.Int).SetString(s, 10)
	if !ok {
		return nil, fmt.Errorf("bad integer %q", s)
	}
	return v, nil
}

// freshRow checks one fresh row through cgo; it returns a text on a mismatch.
func freshRow(name string, a []string, want string) (string, error) {
	switch name {
	case "roman_text":
		n, err := ParseRoman(a[0])
		if err != nil {
			return "", err
		}
		var out strings.Builder
		if err := WriteRoman(n, &out); err != nil {
			return "", fmt.Errorf("roman writer: %w", err)
		}
		if out.String() != a[0] {
			return "", fmt.Errorf("roman writer %q; want %q", out.String(), a[0])
		}
		return freshMatch(strconv.Itoa(int(n)), want)
	case "cardinal", "ordinal", "ordinal_number", "radix", "negative_radix", "balanced_ternary":
		return freshWord(name, a, want)
	case "nearest_fraction_error":
		x, e1 := freshF(a[0])
		d, e2 := freshU(a[1])
		w, e3 := freshF(want)
		if e1 != nil || e2 != nil || e3 != nil {
			return "", fmt.Errorf("bad row %v", a)
		}
		got, err := NearestFractionError(x, d)
		// One binary64 ulp in the reference binade, including subnormals.
		binade := math.Float64frombits(math.Float64bits(w) & (0x7ff << 52))
		ulp := math.Max(binade*0x1p-52, math.SmallestNonzeroFloat64)
		if err != nil {
			return "", fmt.Errorf("nearest fraction error: %w", err)
		}
		if math.IsNaN(got) || math.IsInf(got, 0) || math.Abs(got-w) > ulp {
			return "", fmt.Errorf("got %g; want %g", got, w)
		}
		return want, nil
	}
	got, err := freshText(name, a)
	if err != nil {
		return "", err
	}
	if got == want {
		return got, nil
	}
	if strings.HasPrefix(name, "best_fraction") {
		for _, alt := range strings.Split(want, "|") {
			if got == alt {
				return got, nil
			}
		}
	}
	return "", fmt.Errorf("got %q; want %q", got, want)
}

func freshWord(name string, a []string, want string) (string, error) {
	n, err := freshBig(a[0])
	if err != nil {
		return "", err
	}
	out := make([]byte, 2048)
	var base uint32
	if name == "radix" || name == "negative_radix" {
		b, err := strconv.ParseUint(a[1], 10, 32)
		if err != nil {
			return "", err
		}
		base = uint32(b)
	}
	var got string
	var parse func() (*big.Int, error)
	switch name {
	case "cardinal":
		got, err = WriteCardinal(n, out)
		parse = func() (*big.Int, error) { return ParseCardinal(want) }
	case "ordinal":
		got, err = WriteOrdinal(n, out)
	case "ordinal_number":
		got, err = WriteOrdinalNumber(n, out)
	case "radix":
		got, err = WriteRadix(n, base, out)
		parse = func() (*big.Int, error) { return ParseRadix(want, base) }
	case "negative_radix":
		got, err = WriteNegativeRadix(n, base, out)
		parse = func() (*big.Int, error) { return ParseNegativeRadix(want, base) }
	default:
		got, err = WriteBalancedTernary(n, out)
		parse = func() (*big.Int, error) { return ParseBalancedTernary(want) }
	}
	if err != nil {
		return "", err
	}
	if parse != nil { // independent reader text must parse back to the argument
		if err := freshRead(parse, want, n); err != nil {
			return "", err
		}
	}
	return freshMatch(got, want)
}

func freshMatch(got, want string) (string, error) {
	if got != want {
		return "", fmt.Errorf("got %q; want %q", got, want)
	}
	return got, nil
}

func freshRead(parse func() (*big.Int, error), text string, want *big.Int) error {
	got, err := parse()
	if err != nil {
		return fmt.Errorf("reader text %q: %w", text, err)
	}
	if got.Cmp(want) != 0 {
		return fmt.Errorf("reader text %q parsed to %v; want %s", text, got, want)
	}
	return nil
}

func freshText(name string, a []string) (string, error) {
	var f Fraction
	var err error
	switch name {
	case "decimal_text_to_fraction":
		f, err = DecimalTextToFraction(a[0])
	case "float_to_fraction_exact":
		x, e := freshF(a[0])
		if e != nil {
			return "", e
		}
		f, err = FloatToFractionExact(x)
	case "best_fraction":
		x, e1 := freshF(a[0])
		d, e2 := freshU(a[1])
		if e1 != nil || e2 != nil {
			return "", fmt.Errorf("bad row %v", a)
		}
		f, err = BestFraction(x, d)
	case "best_fraction_exact":
		n, e1 := freshBig(a[0])
		d, e2 := freshBig(a[1])
		m, e3 := freshU(a[2])
		if e1 != nil || e2 != nil || e3 != nil {
			return "", fmt.Errorf("bad row %v", a)
		}
		f, err = BestFractionExact(n, d, m)
	case "best_fraction_text":
		m, e := freshU(a[1])
		if e != nil {
			return "", e
		}
		f, err = BestFractionText(a[0], m)
	case "parse_fraction":
		f, err = ParseFraction(a[0])
	default:
		return freshOther(name, a)
	}
	if err != nil {
		return "", err
	}
	return f.Num.String() + "/" + f.Den.String(), nil
}

func freshOther(name string, a []string) (string, error) {
	n, err := freshBig(a[0])
	if name == "nearest_fraction_of" || name == "write_feet_inches" {
		x, e1 := freshF(a[0])
		d, e2 := freshU(a[1])
		if e1 != nil || e2 != nil {
			return "", fmt.Errorf("bad row %v", a)
		}
		if name == "write_feet_inches" {
			return WriteFeetInches(x, d)
		}
		v, err := NearestFractionOf(x, d)
		if err != nil {
			return "", err
		}
		return fmt.Sprintf("%s,%s,%s", v.Whole, v.Num, v.Den), nil
	}
	if err != nil {
		return "", err
	}
	if name == "is_terminating_decimal" {
		return strconv.FormatBool(IsTerminatingDecimal(n)), nil
	}
	if name == "decimal_digits_needed" {
		v, err := DecimalDigitsNeeded(n)
		return strconv.FormatUint(uint64(v), 10), err
	}
	d, err := freshBig(a[1])
	if err != nil {
		return "", err
	}
	switch name {
	case "write_mixed":
		return WriteMixed(n, d)
	case "write_fraction":
		return WriteFraction(n, d)
	case "fraction_to_decimal_text":
		modes := map[string]Rounding{"half-even": numconv.HalfEven, "half-up": numconv.HalfUp, "toward-zero": numconv.TowardZero}
		mode, ok := modes[a[3]]
		digits, e := strconv.Atoi(a[2])
		if !ok || e != nil {
			return "", fmt.Errorf("bad row %v", a)
		}
		v, exact, err := FractionToDecimalText(n, d, digits, mode)
		flag := "inexact"
		if exact {
			flag = "exact"
		}
		return v + "|" + flag, err
	}
	return "", fmt.Errorf("unknown function %q", name)
}

// checkFresh replays every row of the table through cgo and checks that each
// of the 21 groups covering 26 functions has at least 50 rows. It returns the first failure.
func checkFresh(data string) error {
	lines := strings.Split(strings.TrimSpace(data), "\n")
	if len(lines) < 3 {
		return fmt.Errorf("fresh table is empty")
	}
	counts := make(map[string]int)
	for _, line := range lines[2:] {
		c := strings.Split(line, "\t")
		if len(c) != 4 {
			return fmt.Errorf("bad fresh row: %q", line)
		}
		if _, err := freshRow(c[0], strings.Split(c[1], ";"), c[2]); err != nil {
			return fmt.Errorf("%s(%s): %w", c[0], c[1], err)
		}
		counts[c[0]]++
	}
	for _, name := range freshGroups {
		if counts[name] < 50 {
			return fmt.Errorf("group %s: %d fresh rows; need 50", name, counts[name])
		}
	}
	if len(counts) != len(freshGroups) {
		return fmt.Errorf("unexpected function groups: %v", counts)
	}
	return nil
}

// TestFreshOracleRowsThroughCgo sends the fresh oracle table through cgo.
func TestFreshOracleRowsThroughCgo(t *testing.T) {
	data, err := os.ReadFile(freshTable)
	if err != nil {
		t.Fatal(err)
	}
	if err := checkFresh(string(data)); err != nil {
		t.Fatal(err)
	}
}

// TestFreshTableMissingGroupFails removes one group at a time; the check must fail and name it.
func TestFreshTableMissingGroupFails(t *testing.T) {
	data, err := os.ReadFile(freshTable)
	if err != nil {
		t.Fatal(err)
	}
	lines := strings.Split(strings.TrimSpace(string(data)), "\n")
	for _, name := range freshGroups {
		kept := []string{}
		for i, line := range lines {
			if i < 2 || !strings.HasPrefix(line, name+"\t") {
				kept = append(kept, line)
			}
		}
		err := checkFresh(strings.Join(kept, "\n"))
		if err == nil || !strings.Contains(err.Error(), "group "+name+":") {
			t.Errorf("without %s: got %v", name, err)
		}
	}
}

// TestFreshTableWrongResultFails changes one result per group; each must fail.
func TestFreshTableWrongResultFails(t *testing.T) {
	data, err := os.ReadFile(freshTable)
	if err != nil {
		t.Fatal(err)
	}
	for _, name := range freshGroups {
		lines := strings.Split(strings.TrimSpace(string(data)), "\n")
		for i, line := range lines {
			if strings.HasPrefix(line, name+"\t") {
				columns := strings.Split(line, "\t")
				columns[2] += "!"
				lines[i] = strings.Join(columns, "\t")
				break
			}
		}
		if err := checkFresh(strings.Join(lines, "\n")); err == nil {
			t.Errorf("a wrong result for %s passed", name)
		}
	}
}
