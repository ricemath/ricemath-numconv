package numconv

import (
	"errors"
	"math/big"
	"strings"
	"testing"
)

type radixWriter func(*big.Int, []byte) (string, error)

type radixShape struct {
	function string
	write    func(v *big.Int, args []string, out []byte) (string, error)
	parse    func(text string, args []string) (*big.Int, error)
}

var radixShapes = []radixShape{
	{
		"radix",
		func(v *big.Int, a []string, out []byte) (string, error) { return WriteRadix(v, baseOf(a), out) },
		func(s string, a []string) (*big.Int, error) { return ParseRadix(s, baseOf(a)) },
	},
	{
		"negative_radix",
		func(v *big.Int, a []string, out []byte) (string, error) {
			return WriteNegativeRadix(v, baseOf(a), out)
		},
		func(s string, a []string) (*big.Int, error) { return ParseNegativeRadix(s, baseOf(a)) },
	},
	{
		"balanced_ternary",
		func(v *big.Int, _ []string, out []byte) (string, error) { return WriteBalancedTernary(v, out) },
		func(s string, _ []string) (*big.Int, error) { return ParseBalancedTernary(s) },
	},
}

func TestReplayRadixFixtures(t *testing.T) {
	for _, sh := range radixShapes {
		rep := replayInt(t, sh.function, func(v *big.Int, a []string) (string, error) {
			return sh.write(v, a, make([]byte, 129))
		})
		rows := loadRows(t, sh.function)
		if rep.Rows != len(rows) {
			t.Fatalf("%s: rows %d", sh.function, rep.Rows)
		}
		for _, row := range rows {
			v, err := sh.parse(row.Value, row.Args[1:])
			if err != nil || v.Cmp(bigOf(row.Args[0])) != 0 {
				t.Fatalf("%s %v: parsed %v, %v", sh.function, row.Args, v, err)
			}
		}
	}
}

func roundTripRadix(t *testing.T, v *big.Int) {
	t.Helper()
	out := make([]byte, 129)
	for base := uint32(2); base <= 36; base++ {
		for _, sh := range radixShapes[:2] {
			text, err := sh.write(v, []string{itoa(base)}, out)
			if err != nil {
				t.Fatal(err)
			}
			for _, s := range []string{text, strings.ToUpper(text)} {
				if got, err := sh.parse(s, []string{itoa(base)}); err != nil || got.Cmp(v) != 0 {
					t.Fatalf("%s %v base %d: %q gave %v, %v", sh.function, v, base, s, got, err)
				}
			}
			if sh.function == "negative_radix" && strings.HasPrefix(text, "0") && text != "0" {
				t.Fatalf("leading zero: %q", text)
			}
		}
	}
	text, err := WriteBalancedTernary(v, out)
	if err != nil {
		t.Fatal(err)
	}
	if got, err := ParseBalancedTernary(text); err != nil || got.Cmp(v) != 0 {
		t.Fatalf("ternary %v: %q gave %v, %v", v, text, got, err)
	}
}

func itoa(n uint32) string { return big.NewInt(int64(n)).String() }

func TestParseRadixAllBasesRoundTripFullWidthValues(t *testing.T) {
	one := bi(1)
	for _, v := range []*big.Int{
		minI128, new(big.Int).Add(minI128, one), maxI128, new(big.Int).Sub(maxI128, one), bi(0), bi(1), bi(-1),
	} {
		roundTripRadix(t, v)
	}
	state := bi(17)
	for v := int64(-256); v <= 256; v++ {
		roundTripRadix(t, bi(v))
		roundTripRadix(t, asSigned(lcg(state)))
	}
	for shift := range uint(127) {
		p := new(big.Int).Lsh(one, shift)
		for off := int64(-1); off <= 1; off++ {
			roundTripRadix(t, new(big.Int).Add(p, bi(off)))
			roundTripRadix(t, new(big.Int).Add(new(big.Int).Neg(p), bi(off)))
		}
	}
}

func TestParseRadixInvalidInputsNameTheArgument(t *testing.T) {
	out := make([]byte, 129)
	for i := range out {
		out[i] = 42
	}
	for _, base := range []uint32{0, 1, 37, ^uint32(0)} {
		_, e1 := WriteRadix(bi(1), base, out)
		_, e2 := WriteNegativeRadix(bi(1), base, out)
		_, e3 := ParseRadix("1", base)
		_, e4 := ParseNegativeRadix("1", base)
		for _, err := range []error{e1, e2, e3, e4} {
			wantInvalid(t, err, "base")
		}
		for _, b := range out {
			if b != 42 {
				t.Fatal("out changed")
			}
		}
	}
	for _, text := range []string{"", "-", "+1", " 1", "1 ", "1_0", "é", "2", "--1", "1\n"} {
		_, err := ParseRadix(text, 2)
		wantInvalid(t, err, "text")
	}
	for _, text := range []string{"", "-1", "+1", " 1", "1_0", "é", "2"} {
		_, err := ParseNegativeRadix(text, 2)
		wantInvalid(t, err, "text")
	}
	for _, text := range []string{"", "1", "2", " +", "+ ", "é", "_", "\n"} {
		_, err := ParseBalancedTernary(text)
		wantInvalid(t, err, "text")
	}
}

func TestWriteRadixShortBuffersStayUnchanged(t *testing.T) {
	for _, v := range []*big.Int{minI128, maxI128, bi(0), bi(-1), bi(1)} {
		full := make([]byte, 129)
		for base := uint32(2); base <= 36; base++ {
			for _, sh := range radixShapes {
				text, err := sh.write(v, []string{itoa(base)}, full)
				if err != nil {
					t.Fatal(err)
				}
				for size := range len(text) {
					out := make([]byte, 129)
					for i := range out {
						out[i] = 42
					}
					_, err := sh.write(v, []string{itoa(base)}, out[:size])
					var le *LengthError
					if !errors.As(err, &le) || le.Name != "out" || le.Expected != len(text) || le.Found != size {
						t.Fatalf("%s: %v", sh.function, err)
					}
					for _, b := range out {
						if b != 42 {
							t.Fatal("out changed")
						}
					}
				}
			}
		}
	}
}

func TestParseRadixOverflowAndBoundaryCancellation(t *testing.T) {
	above := new(big.Int).Add(maxI128, bi(1)).String()
	got, err := ParseRadix(above, 10)
	wantOverflow(t, got, err, "parse_radix")
	if got, err := ParseRadix("-"+above, 10); err != nil || got.Cmp(minI128) != 0 {
		t.Fatalf("min: %v, %v", got, err)
	}
	below := "-" + new(big.Int).Add(new(big.Int).Add(maxI128, bi(1)), bi(1)).String()
	got, err = ParseRadix(below, 10)
	wantOverflow(t, got, err, "parse_radix")
	for _, text := range []string{strings.Repeat("1", 130), strings.Repeat("z", 130)} {
		got, err = ParseNegativeRadix(text, 36)
		wantOverflow(t, got, err, "parse_negative_radix")
		got, err = ParseRadix(text, 36)
		wantOverflow(t, got, err, "parse_radix")
	}
	for _, d := range []string{"+", "-"} {
		got, err = ParseBalancedTernary(strings.Repeat(d, 100))
		wantOverflow(t, got, err, "parse_balanced_ternary")
	}
	for _, c := range []struct {
		got *big.Int
		err error
	}{} {
		_ = c
	}
	a, _ := ParseRadix("0001", 2)
	b, _ := ParseNegativeRadix("0001", 2)
	c, _ := ParseBalancedTernary("00+")
	if a.Int64() != 1 || b.Int64() != 1 || c.Int64() != 1 {
		t.Fatal("leading zeros")
	}
}
