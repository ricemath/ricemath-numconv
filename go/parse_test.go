package numconv

import (
	"errors"
	"math/big"
	"strings"
	"testing"
	"unicode/utf8"
)

func writeCard(v *big.Int) (string, error) { return WriteCardinal(v, make([]byte, 1024)) }

func wantInvalid(t *testing.T, err error, name string) {
	t.Helper()
	var in *InvalidInputError
	if !errors.As(err, &in) || in.Name != name || in.Reason == "" {
		t.Fatalf("want invalid input %q, got %v", name, err)
	}
}

func wantOverflow(t *testing.T, got *big.Int, err error, function string) {
	t.Helper()
	var o *OverflowError
	if !errors.As(err, &o) || o.Function != function {
		t.Fatalf("want overflow of %s, got %v, %v", function, got, err)
	}
}

func TestReplayParseCardinal(t *testing.T) {
	rep := replayInt(t, "cardinal", func(v *big.Int, _ []string) (string, error) { return writeCard(v) })
	if rep.Rows != 141 {
		t.Fatalf("rows %d", rep.Rows)
	}
	replayText(t, "cardinal", "", func(text string, _ []string) (string, error) {
		return text, nil
	})
	for _, row := range loadRows(t, "cardinal") {
		got, err := ParseCardinal(row.Value)
		if err != nil || got.Cmp(bigOf(row.Args[0])) != 0 {
			t.Fatalf("%q: %v, %v", row.Value, got, err)
		}
	}
	rep = replayText(t, "parse_cardinal", "text", func(text string, _ []string) (string, error) {
		v, err := ParseCardinal(text)
		if err != nil {
			return "", err
		}
		return v.String(), nil
	})
	if rep.Rows != rep.ErrorRows {
		t.Fatalf("every parse_cardinal row is an error row: %+v", rep)
	}
}

func roundTripCardinal(t *testing.T, v *big.Int) {
	t.Helper()
	text, err := writeCard(v)
	if err != nil {
		t.Fatal(err)
	}
	if got, err := ParseCardinal(text); err != nil || got.Cmp(v) != 0 {
		t.Fatalf("%s: %v, %v", text, got, err)
	}
}

func TestParseCardinalOfWritePreservesSamples(t *testing.T) {
	for v := int64(-10000); v <= 10000; v++ {
		roundTripCardinal(t, bi(v))
	}
	state := new(big.Int).Set(maxU128)
	for range 4096 {
		roundTripCardinal(t, asSigned(state))
		lcg(state)
	}
	scale := bi(1)
	ten := bi(10)
	for range 39 {
		for _, d := range []int64{-1, 0, 1} {
			v := new(big.Int).Add(scale, bi(d))
			if fitsI128(v) {
				roundTripCardinal(t, v)
				roundTripCardinal(t, new(big.Int).Neg(v))
			}
		}
		if next := new(big.Int).Mul(scale, ten); fitsI128(next) {
			scale = next
		}
	}
	roundTripCardinal(t, minI128)
	roundTripCardinal(t, maxI128)
}

func TestParseCardinalBrokenRulesNameText(t *testing.T) {
	for _, text := range []string{
		"", " ", " one", "one ", "one  hundred", "one\thundred", "one\nhundred", "One", "ONE",
		"one and two", "one hundred and one", "minus zero", "minus", "minus minus one",
		"negative one", "+one", "1", "one-hundred", "twenty one", "twenty-zero", "twenty-ten",
		"twenty--one", "-one", "one-", "ten-one", "zero one", "one zero", "zero thousand",
		"one thousand zero", "hundred", "ten hundred", "one hundred hundred",
		"one hundred one hundred", "one one", "one million one million",
		"one thousand one million", "one thousand million", "one million zero thousand",
		"one millions", "one duodecillion", "first", "one\u00a0hundred", "é", "💯", "one\x00",
		"one thousand ",
	} {
		_, err := ParseCardinal(text)
		wantInvalid(t, err, "text")
		if !strings.HasPrefix(err.Error(), "text:") {
			t.Fatalf("%q: %v", text, err)
		}
	}
}

func TestParseCardinalSignedOverflowIsChecked(t *testing.T) {
	half := new(big.Int).Add(maxI128, bi(1))
	for _, mag := range []*big.Int{half, new(big.Int).Add(maxI128, bi(2)), maxU128} {
		ordinal, err := WriteOrdinal(mag, make([]byte, 1024))
		if err != nil {
			t.Fatal(err)
		}
		cardinal := ""
		for _, p := range [][2]string{{"eighth", "eight"}, {"ninth", "nine"}, {"fifth", "five"}} {
			if prefix, ok := strings.CutSuffix(ordinal, p[0]); ok {
				cardinal = prefix + p[1]
			}
		}
		if cardinal == "" {
			t.Fatalf("no cardinal for %s", ordinal)
		}
		got, err := ParseCardinal(cardinal)
		wantOverflow(t, got, err, "parse_cardinal")
		got, err = ParseCardinal("minus " + cardinal)
		if mag.Cmp(half) == 0 {
			if err != nil || got.Cmp(minI128) != 0 {
				t.Fatalf("minus min: %v, %v", got, err)
			}
		} else {
			wantOverflow(t, got, err, "parse_cardinal")
		}
	}
	got, err := ParseCardinal("nine hundred ninety-nine undecillion")
	wantOverflow(t, got, err, "parse_cardinal")
}

func TestParseCardinalArbitraryTextIsRejectedOrCanonical(t *testing.T) {
	vocabulary := []string{
		"zero", "one", "nine", "ten", "nineteen", "twenty", "twenty-one", "ninety-nine",
		"hundred", "thousand", "million", "undecillion", "minus", "and", "", "One", "💯",
		"one\ttwo", "one\x00", "one-two", "twenty-ten",
	}
	state := uint64(17)
	for length := range 64 {
		for range 64 {
			words := make([]string, 0, length)
			for range length {
				state = state*1664525 + 1013904223
				words = append(words, vocabulary[state%uint64(len(vocabulary))])
			}
			text := strings.Join(words, " ")
			if v, err := ParseCardinal(text); err == nil {
				if back, werr := writeCard(v); werr != nil || back != text {
					t.Fatalf("%q parsed to %v, written %q", text, v, back)
				}
			}
		}
	}
	for c := 0; c <= 0x10ffff; c += 257 {
		if utf8.ValidRune(rune(c)) {
			if _, err := ParseCardinal("one" + string(rune(c)) + "hundred"); err == nil {
				t.Fatalf("accepted rune %x", c)
			}
		}
	}
	if _, err := ParseCardinal(strings.Repeat("one ", 100000)); err == nil {
		t.Fatal("accepted long text")
	}
}
