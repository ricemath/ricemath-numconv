package numconv

import (
	"bytes"
	"errors"
	"math/big"
	"os"
	"reflect"
	"regexp"
	"slices"
	"strings"
	"testing"
)

type bigWriter func(*big.Int, []byte) (string, error)

func TestReplayWriteCardinalWords(t *testing.T) {
	for _, c := range []struct {
		function string
		write    bigWriter
	}{{"cardinal", WriteCardinal}, {"ordinal", WriteOrdinal}, {"ordinal_number", WriteOrdinalNumber}} {
		replayInt(t, c.function, func(v *big.Int, _ []string) (string, error) {
			return c.write(v, make([]byte, 1024))
		})
	}
}

func checkSpacing(t *testing.T, text string) {
	t.Helper()
	if text == "" || text != strings.TrimSpace(text) || strings.Contains(text, "  ") ||
		strings.Contains(text, " and ") || strings.HasSuffix(text, "-") {
		t.Fatalf("bad spacing: %q", text)
	}
}

func mustWrite(t *testing.T, w bigWriter, v *big.Int) string {
	t.Helper()
	s, err := w(v, make([]byte, 1024))
	if err != nil {
		t.Fatal(err)
	}
	return s
}

func TestWriteCardinalFullWidthValuesHaveCleanSpacing(t *testing.T) {
	value := new(big.Int).Set(maxU128)
	for range 4096 {
		checkSpacing(t, mustWrite(t, WriteOrdinal, value))
		checkSpacing(t, mustWrite(t, WriteOrdinalNumber, value))
		signed := asSigned(value)
		positive := mustWrite(t, WriteCardinal, signed)
		checkSpacing(t, positive)
		if negated := new(big.Int).Neg(signed); fitsI128(negated) && signed.Sign() > 0 {
			if other := mustWrite(t, WriteCardinal, negated); other != "minus "+positive {
				t.Fatalf("%q", other)
			}
		}
		lcg(value)
	}
	checkSpacing(t, mustWrite(t, WriteCardinal, minI128))
	checkSpacing(t, mustWrite(t, WriteCardinal, maxI128))
}

func checkBuffers(t *testing.T, w bigWriter, v *big.Int) {
	t.Helper()
	expected := mustWrite(t, w, v)
	for length := range len(expected) {
		short := bytes.Repeat([]byte{0xa5}, length)
		_, err := w(v, short)
		var le *LengthError
		if !errors.As(err, &le) || le.Name != "out" || le.Expected != len(expected) || le.Found != length {
			t.Fatalf("%v: %v", v, err)
		}
		if !bytes.Equal(short, bytes.Repeat([]byte{0xa5}, length)) {
			t.Fatal("short buffer changed")
		}
	}
	exact := make([]byte, len(expected))
	if s, err := w(v, exact); err != nil || s != expected {
		t.Fatalf("exact: %q, %v", s, err)
	}
	extra := bytes.Repeat([]byte{0xa5}, len(expected)+3)
	if s, err := w(v, extra); err != nil || s != expected ||
		!bytes.Equal(extra[len(expected):], []byte{0xa5, 0xa5, 0xa5}) {
		t.Fatalf("extra: %q, %v", s, err)
	}
}

func TestWriteOrdinalShortBuffersNameOutAndStayUnchanged(t *testing.T) {
	for _, v := range []*big.Int{bi(0), bi(1), bi(21), bi(100), bi(1000), bi(1001), maxU128} {
		checkBuffers(t, WriteOrdinal, v)
		checkBuffers(t, WriteOrdinalNumber, v)
	}
	for _, v := range []*big.Int{bi(0), bi(-1), bi(21), minI128, maxI128} {
		checkBuffers(t, WriteCardinal, v)
	}
}

func TestWriteOrdinalRejectsOutOfRangeValue(t *testing.T) {
	_, err := WriteOrdinal(bi(-1), make([]byte, 1024))
	wantInvalid(t, err, "value")
}

func exportedRustNames(t *testing.T) []string {
	t.Helper()
	re := regexp.MustCompile(`(?m)^pub fn (\w+)`)
	var names []string
	for _, f := range []string{"parse", "radix", "roman", "words"} {
		data, err := os.ReadFile("../src/" + f + ".rs")
		if err != nil {
			t.Fatal(err)
		}
		text, _, _ := strings.Cut(string(data), "#[cfg(test)]")
		for _, m := range re.FindAllStringSubmatch(text, -1) {
			names = append(names, m[1])
		}
	}
	slices.Sort(names)
	return names
}

func TestEveryRustFunctionHasAGoFunction(t *testing.T) {
	ports := map[string]any{
		"parse_cardinal":         ParseCardinal,
		"write_radix":            WriteRadix,
		"parse_radix":            ParseRadix,
		"write_negative_radix":   WriteNegativeRadix,
		"parse_negative_radix":   ParseNegativeRadix,
		"write_balanced_ternary": WriteBalancedTernary,
		"parse_balanced_ternary": ParseBalancedTernary,
		"write_roman":            WriteRoman,
		"parse_roman":            ParseRoman,
		"write_cardinal":         WriteCardinal,
		"write_ordinal":          WriteOrdinal,
		"write_ordinal_number":   WriteOrdinalNumber,
	}
	var have []string
	for name, fn := range ports {
		if reflect.TypeOf(fn).Kind() != reflect.Func {
			t.Fatalf("%s is not a function", name)
		}
		have = append(have, name)
	}
	slices.Sort(have)
	if want := exportedRustNames(t); !slices.Equal(have, want) {
		t.Fatalf("Rust functions %v, Go functions %v", want, have)
	}
}
