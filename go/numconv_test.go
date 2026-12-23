package numconv

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"testing"

	"github.com/ricemath/ricemath-numconv/go/internal/fixture"
)

func TestVersionMatchesCargo(t *testing.T) {
	data, err := os.ReadFile("../Cargo.toml")
	if err != nil {
		t.Fatal(err)
	}
	m := regexp.MustCompile(`(?m)^version = "([^"]+)"`).FindSubmatch(data)
	if m == nil || string(m[1]) != Version {
		t.Fatalf("Version %q does not match Cargo.toml", Version)
	}
}

func TestErrors(t *testing.T) {
	sentinels := []error{ErrInvalidInput, ErrLength, ErrOverflow, ErrWrite}
	cases := []struct {
		err  error
		own  error
		text string
	}{
		{&InvalidInputError{Name: "x", Reason: "bad"}, ErrInvalidInput, "x: bad"},
		{&LengthError{Name: "out", Expected: 4, Found: 2}, ErrLength, "out: length 2, expected 4"},
		{&OverflowError{Function: "f"}, ErrOverflow, "f: the value does not fit"},
		{&WriteError{}, ErrWrite, "the writer reported an error"},
	}
	for _, c := range cases {
		wrapped := fmt.Errorf("wrap: %w", c.err)
		for _, s := range sentinels {
			if got := errors.Is(wrapped, s); got != errors.Is(c.own, s) {
				t.Errorf("%T: Is(%v) = %v", c.err, s, got)
			}
		}
		if c.err.Error() != c.text {
			t.Errorf("text %q, want %q", c.err.Error(), c.text)
		}
	}
	var in *InvalidInputError
	if !errors.As(fmt.Errorf("w: %w", cases[0].err), &in) || in.Name != "x" || in.Reason != "bad" {
		t.Error("As InvalidInputError")
	}
	var le *LengthError
	if !errors.As(cases[1].err, &le) || le.Expected != 4 || le.Found != 2 {
		t.Error("As LengthError")
	}
	var oe *OverflowError
	if !errors.As(cases[2].err, &oe) || oe.Function != "f" {
		t.Error("As OverflowError")
	}
	var we *WriteError
	if !errors.As(cases[3].err, &we) {
		t.Error("As WriteError")
	}
}

func TestFixtureReader(t *testing.T) {
	tab, err := fixture.Read("../tests/fixtures/values.tsv")
	if err != nil {
		t.Fatal(err)
	}
	if len(tab.Rows) != 4641 {
		t.Fatalf("rows %d", len(tab.Rows))
	}
	want := []string{"function", "args", "error", "value", "scale"}
	if fmt.Sprint(tab.Columns) != fmt.Sprint(want) {
		t.Fatalf("columns %v", tab.Columns)
	}
	if tab.Col("value") != 3 || tab.Col("nope") != -1 {
		t.Error("Col")
	}
}

func TestFixtureReaderRefusesShortRow(t *testing.T) {
	p := filepath.Join(t.TempDir(), "x.tsv")
	if err := os.WriteFile(p, []byte("# c\na\tb\n1\t2\n3\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := fixture.Read(p); err == nil {
		t.Fatal("expected an error")
	}
	if err := os.WriteFile(p, []byte("# c\na\tb\n1\t2\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	tab, err := fixture.Read(p)
	if err != nil || len(tab.Rows) != 1 || tab.Columns[1] != "b" {
		t.Fatalf("%v %v", tab, err)
	}
}

func TestFixtureFloats(t *testing.T) {
	for _, s := range []string{"nan", "inf", "-inf", "1.5"} {
		if _, ok, err := fixture.Float(s); err != nil || !ok {
			t.Errorf("Float(%q): %v %v", s, ok, err)
		}
	}
	if _, ok, err := fixture.Float("-"); err != nil || ok {
		t.Error("dash")
	}
	if v, err := fixture.Floats("1,2.5", ","); err != nil || len(v) != 2 || v[1] != 2.5 {
		t.Errorf("Floats %v %v", v, err)
	}
	if v, err := fixture.Floats("-", ","); err != nil || len(v) != 0 {
		t.Errorf("Floats dash %v %v", v, err)
	}
}
