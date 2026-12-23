package numconv

import (
	"errors"
	"math/big"
	"strconv"
	"strings"
	"testing"
)

type failWriter struct{}

func (failWriter) Write([]byte) (int, error) { return 0, errors.New("closed") }

func romanOf(v uint16) (string, error) {
	var sb strings.Builder
	err := WriteRoman(v, &sb)
	return sb.String(), err
}

func TestReplayParseRomanBothDirections(t *testing.T) {
	rep := replayInt(t, "roman", func(v *big.Int, _ []string) (string, error) { return romanOf(uint16(v.Int64())) })
	if rep.Rows != 3999 {
		t.Fatalf("rows %d", rep.Rows)
	}
	replayText(t, "roman", "", func(text string, _ []string) (string, error) { return text, nil })
	for _, row := range loadRows(t, "roman") {
		want, _ := strconv.ParseUint(row.Args[0], 10, 16)
		if got, err := ParseRoman(row.Value); err != nil || uint64(got) != want {
			t.Fatalf("%s: %v, %v", row.Value, got, err)
		}
	}
}

func TestReplayParseRomanInputRules(t *testing.T) {
	rep := replayText(t, "parse_roman", "text", func(text string, _ []string) (string, error) {
		v, err := ParseRoman(text)
		return strconv.Itoa(int(v)), err
	})
	if rep.Rows != 10 || rep.ErrorRows != 10 {
		t.Fatalf("%+v", rep)
	}
	for _, v := range []uint16{0, 4000} {
		_, err := romanOf(v)
		wantInvalid(t, err, "value")
	}
	_, err := ParseRoman(strings.Repeat("M", 70000))
	wantInvalid(t, err, "text")
	if err := WriteRoman(1, failWriter{}); !errors.Is(err, ErrWrite) {
		t.Fatalf("writer error: %v", err)
	}
}
