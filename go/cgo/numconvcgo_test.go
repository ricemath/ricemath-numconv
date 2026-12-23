//go:build cgo

package numconvcgo

import (
	"bytes"
	"errors"
	"fmt"
	"math"
	"math/big"
	"strconv"
	"strings"
	"sync"
	"testing"

	numconv "github.com/ricemath/ricemath-numconv/go"
	"github.com/ricemath/ricemath-numconv/go/internal/fixture"
)

// tolerance is the relative tolerance of the row check (the replay helper
// of package numconv uses 0: text must be equal).
const tolerance = 0.0

type fixtureRow struct {
	Args  []string
	Error string
	Value string
}

var (
	tableOnce sync.Once
	table     *fixture.Table
	tableErr  error
)

// loadRows gives the rows of one function of values.tsv (a short copy of the helper of go/replay_test.go).
func loadRows(t testing.TB, function string) []fixtureRow {
	t.Helper()
	tableOnce.Do(func() { table, tableErr = fixture.Read("../../tests/fixtures/values.tsv") })
	if tableErr != nil {
		t.Fatal(tableErr)
	}
	fc, ac, ec, vc := table.Col("function"), table.Col("args"), table.Col("error"), table.Col("value")
	if fc < 0 || ac < 0 || ec < 0 || vc < 0 {
		t.Fatal("values.tsv lacks a column")
	}
	var rows []fixtureRow
	for _, c := range table.Rows {
		if c[fc] == function {
			rows = append(rows, fixtureRow{Args: strings.Split(c[ac], ";"), Error: c[ec], Value: c[vc]})
		}
	}
	if len(rows) == 0 {
		t.Fatalf("no fixture rows for %s", function)
	}
	return rows
}

func relError(got, want string) float64 {
	if got == want {
		return 0
	}
	g, errG := strconv.ParseFloat(got, 64)
	w, errW := strconv.ParseFloat(want, 64)
	if errG != nil || errW != nil {
		return 1
	}
	if w == 0 {
		return math.Abs(g)
	}
	return math.Abs(g-w) / math.Abs(w)
}

func kindOf(err error) string {
	switch {
	case err == nil:
		return ""
	case errors.Is(err, numconv.ErrInvalidInput):
		return "invalid"
	case errors.Is(err, numconv.ErrLength):
		return "length"
	case errors.Is(err, numconv.ErrOverflow):
		return "overflow"
	default:
		return "other: " + err.Error()
	}
}

func bigOf(s string) *big.Int {
	v, ok := new(big.Int).SetString(s, 10)
	if !ok {
		panic("not an integer: " + s)
	}
	return v
}

func baseOf(s string) uint32 {
	v, err := strconv.ParseUint(s, 10, 32)
	if err != nil {
		panic(err)
	}
	return uint32(v)
}

type call func(args []string) (string, error)

// agree runs the rows of function through the pure Go call and the cgo call.
// Both must give a value or the same error kind (and, for an invalid input,
// the same name), both must pass the row check, and values differ by at most
// twice the tolerance. It logs the count of rows with equal bits.
func agree(t *testing.T, function string, goCall, cgoCall call) {
	t.Helper()
	rows := loadRows(t, function)
	equal, failed := 0, []string{}
	for _, row := range rows {
		gv, gerr := goCall(row.Args)
		cv, cerr := cgoCall(row.Args)
		if kindOf(gerr) != kindOf(cerr) {
			failed = append(failed, fmt.Sprintf("%v: go %v, cgo %v", row.Args, gerr, cerr))
			continue
		}
		if gerr != nil {
			var gi, ci *numconv.InvalidInputError
			if errors.As(gerr, &gi) && (!errors.As(cerr, &ci) || gi.Name != ci.Name) {
				failed = append(failed, fmt.Sprintf("%v: names differ: %v, %v", row.Args, gerr, cerr))
			}
			if row.Error != kindOf(gerr) {
				failed = append(failed, fmt.Sprintf("%v: error %q, row says %q", row.Args, kindOf(gerr), row.Error))
			}
			continue
		}
		if row.Error != "" || relError(gv, row.Value) > tolerance || relError(cv, row.Value) > tolerance || relError(cv, gv) > 2*tolerance {
			failed = append(failed, fmt.Sprintf("%v: go %q, cgo %q, row %q (%s)", row.Args, gv, cv, row.Value, row.Error))
			continue
		}
		if cv == gv {
			equal++
		}
	}
	t.Logf("%s: rows %d, rows with equal bits %d", function, len(rows), equal)
	if len(failed) > 0 {
		t.Errorf("failed rows: %d of %d\n%s", len(failed), len(rows), strings.Join(failed[:min(10, len(failed))], "\n"))
	}
}

func writeCall(fn func(*big.Int, []byte) (string, error)) call {
	return func(a []string) (string, error) { return fn(bigOf(a[0]), make([]byte, 1024)) }
}

func baseCall(fn func(*big.Int, uint32, []byte) (string, error)) call {
	return func(a []string) (string, error) { return fn(bigOf(a[0]), baseOf(a[1]), make([]byte, 1024)) }
}

func romanCall(fn func(uint16, interface{ Write([]byte) (int, error) }) error) call {
	return func(a []string) (string, error) {
		n, err := strconv.ParseUint(a[0], 10, 16)
		if err != nil {
			return "", err
		}
		var b bytes.Buffer
		err = fn(uint16(n), &b)
		return b.String(), err
	}
}

func intText(v *big.Int, err error) (string, error) {
	if err != nil {
		return "", err
	}
	return v.String(), nil
}

func TestAgreeRoman(t *testing.T) {
	agree(t, "roman",
		romanCall(func(v uint16, w interface{ Write([]byte) (int, error) }) error { return numconv.WriteRoman(v, w) }),
		romanCall(func(v uint16, w interface{ Write([]byte) (int, error) }) error { return WriteRoman(v, w) }))
}

func TestAgreeParseRoman(t *testing.T) {
	text := func(f func(string) (uint16, error)) call {
		return func(a []string) (string, error) {
			v, err := f(a[0])
			return strconv.Itoa(int(v)), err
		}
	}
	agree(t, "parse_roman", text(numconv.ParseRoman), text(ParseRoman))
}

func TestAgreeWriters(t *testing.T) {
	agree(t, "cardinal", writeCall(numconv.WriteCardinal), writeCall(WriteCardinal))
	agree(t, "ordinal", writeCall(numconv.WriteOrdinal), writeCall(WriteOrdinal))
	agree(t, "ordinal_number", writeCall(numconv.WriteOrdinalNumber), writeCall(WriteOrdinalNumber))
	agree(t, "radix", baseCall(numconv.WriteRadix), baseCall(WriteRadix))
	agree(t, "negative_radix", baseCall(numconv.WriteNegativeRadix), baseCall(WriteNegativeRadix))
	agree(t, "balanced_ternary", writeCall(numconv.WriteBalancedTernary), writeCall(WriteBalancedTernary))
}

func TestAgreeParseCardinal(t *testing.T) {
	agree(t, "parse_cardinal",
		func(a []string) (string, error) { return intText(numconv.ParseCardinal(a[0])) },
		func(a []string) (string, error) { return intText(ParseCardinal(a[0])) })
}

// TestAgreeParsersOnWriterText checks the three parsers that have no row in
// values.tsv: they read the text of the writer rows, and give the value back.
func TestAgreeParsersOnWriterText(t *testing.T) {
	for _, row := range loadRows(t, "radix") {
		if row.Error != "" {
			continue
		}
		v, base := bigOf(row.Args[0]), baseOf(row.Args[1])
		g, gerr := intText(numconv.ParseRadix(row.Value, base))
		c, cerr := intText(ParseRadix(row.Value, base))
		if gerr != nil || cerr != nil || g != c || c != v.String() {
			t.Fatalf("parse_radix %q base %d: go %q %v, cgo %q %v, want %s", row.Value, base, g, gerr, c, cerr, v)
		}
	}
	for _, row := range loadRows(t, "negative_radix") {
		if row.Error != "" {
			continue
		}
		v, base := bigOf(row.Args[0]), baseOf(row.Args[1])
		g, gerr := intText(numconv.ParseNegativeRadix(row.Value, base))
		c, cerr := intText(ParseNegativeRadix(row.Value, base))
		if gerr != nil || cerr != nil || g != c || c != v.String() {
			t.Fatalf("parse_negative_radix %q base %d: go %q %v, cgo %q %v, want %s", row.Value, base, g, gerr, c, cerr, v)
		}
	}
	for _, row := range loadRows(t, "balanced_ternary") {
		if row.Error != "" {
			continue
		}
		g, gerr := intText(numconv.ParseBalancedTernary(row.Value))
		c, cerr := intText(ParseBalancedTernary(row.Value))
		if gerr != nil || cerr != nil || g != c || c != row.Args[0] {
			t.Fatalf("parse_balanced_ternary %q: go %q %v, cgo %q %v, want %s", row.Value, g, gerr, c, cerr, row.Args[0])
		}
	}
}

// TestAgreeParseOnWriterRows reads the text of the good roman and cardinal rows with both parsers.
func TestAgreeParseOnWriterRows(t *testing.T) {
	for _, row := range loadRows(t, "cardinal") {
		if row.Error != "" {
			continue
		}
		g, gerr := intText(numconv.ParseCardinal(row.Value))
		c, cerr := intText(ParseCardinal(row.Value))
		if gerr != nil || cerr != nil || g != c || c != row.Args[0] {
			t.Fatalf("parse_cardinal %q: go %q %v, cgo %q %v, want %s", row.Value, g, gerr, c, cerr, row.Args[0])
		}
	}
	for _, row := range loadRows(t, "roman") {
		g, gerr := numconv.ParseRoman(row.Value)
		c, cerr := ParseRoman(row.Value)
		if gerr != nil || cerr != nil || g != c || strconv.Itoa(int(c)) != row.Args[0] {
			t.Fatalf("parse_roman %q: go %d %v, cgo %d %v, want %s", row.Value, g, gerr, c, cerr, row.Args[0])
		}
	}
}

// TestInvalidInputsHaveTheSameTypeAndName checks the error type and input name against package numconv.
func TestInvalidInputsHaveTheSameTypeAndName(t *testing.T) {
	huge := new(big.Int).Lsh(big.NewInt(1), 127)
	cases := []struct {
		name     string
		goErr    error
		cgoErr   error
		wantName string
	}{
		{"roman zero", numconv.WriteRoman(0, &bytes.Buffer{}), WriteRoman(0, &bytes.Buffer{}), "value"},
		{"radix base", second(numconv.WriteRadix(big.NewInt(5), 1, make([]byte, 8))), second(WriteRadix(big.NewInt(5), 1, make([]byte, 8))), "base"},
		{"radix range", second(numconv.WriteRadix(huge, 10, make([]byte, 80))), second(WriteRadix(huge, 10, make([]byte, 80))), "value"},
		{"ordinal negative", second(numconv.WriteOrdinal(big.NewInt(-1), make([]byte, 80))), second(WriteOrdinal(big.NewInt(-1), make([]byte, 80))), "value"},
		{"parse roman", second(numconv.ParseRoman("IIII")), second(ParseRoman("IIII")), "text"},
		{"parse empty", second(numconv.ParseRoman("")), second(ParseRoman("")), "text"},
		{"parse radix digit", second(numconv.ParseRadix("12", 2)), second(ParseRadix("12", 2)), "text"},
		{"parse cardinal", second(numconv.ParseCardinal("one thousand and")), second(ParseCardinal("one thousand and")), "text"},
	}
	for _, c := range cases {
		var gi, ci *numconv.InvalidInputError
		if !errors.As(c.goErr, &gi) || !errors.As(c.cgoErr, &ci) {
			t.Errorf("%s: go %v, cgo %v: want InvalidInputError", c.name, c.goErr, c.cgoErr)
			continue
		}
		if gi.Name != c.wantName || ci.Name != gi.Name || ci.Reason == "" {
			t.Errorf("%s: names go %q, cgo %q, want %q (reason %q)", c.name, gi.Name, ci.Name, c.wantName, ci.Reason)
		}
	}
	var le *numconv.LengthError
	_, err := WriteCardinal(big.NewInt(123), make([]byte, 3))
	if !errors.As(err, &le) || le.Name != "out" || le.Found != 3 || le.Expected != len("one hundred twenty-three") {
		t.Errorf("short buffer: %+v", err)
	}
	var oe *numconv.OverflowError
	_, err = ParseCardinal("one undecillion")
	if err != nil {
		t.Errorf("one undecillion should parse: %v", err)
	}
	_, err = ParseRadix("zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz", 36)
	if !errors.As(err, &oe) || oe.Function != "parse_radix" {
		t.Errorf("overflow: %v", err)
	}
}

func second[T any](_ T, err error) error { return err }

// TestConcurrentCalls: 8 goroutines call the cgo functions at once with their own valid and invalid inputs.
func TestConcurrentCalls(t *testing.T) {
	var wg sync.WaitGroup
	errs := make(chan string, 8)
	for g := uint32(0); g < 8; g++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for i := 0; i < 300; i++ {
				v := big.NewInt(int64(g)*100000 + int64(i))
				if g%2 == 1 { // invalid: base outside 2 to 36, or a bad text
					if _, err := WriteRadix(v, 37+g, make([]byte, 64)); kindOf(err) != "invalid" {
						errs <- fmt.Sprintf("g%d i%d: want invalid, got %v", g, i, err)
						return
					}
					_, err := ParseRoman(strings.Repeat("I", int(4+g)))
					var in *numconv.InvalidInputError
					if !errors.As(err, &in) || in.Name != "text" {
						errs <- fmt.Sprintf("g%d i%d: roman %v", g, i, err)
						return
					}
					continue
				}
				got, err := WriteRadix(v, 2+g, make([]byte, 64))
				want := strconv.FormatInt(v.Int64(), int(2+g))
				if err != nil || got != want {
					errs <- fmt.Sprintf("g%d i%d: got %q %v, want %q", g, i, got, err, want)
					return
				}
				back, err := ParseRadix(got, 2+g)
				if err != nil || back.Cmp(v) != 0 {
					errs <- fmt.Sprintf("g%d i%d: parse back %v %v", g, i, back, err)
					return
				}
			}
		}()
	}
	wg.Wait()
	close(errs)
	for e := range errs {
		t.Error(e)
	}
}

// firstGood gives the arguments of the first row of a function without an error.
func firstGood(b *testing.B, function string) []string {
	for _, r := range loadRows(b, function) {
		if r.Error == "" {
			return r.Args
		}
	}
	b.Fatalf("no good row for %s", function)
	return nil
}

func benchParseCardinal(b *testing.B, parse func(string) (*big.Int, error)) {
	// values.tsv has no good parse_cardinal row: the text is the value of the first good cardinal row.
	var text string
	for _, r := range loadRows(b, "cardinal") {
		if r.Error == "" {
			text = r.Value
			break
		}
	}
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		if _, err := parse(text); err != nil {
			b.Fatal(err)
		}
	}
}

func benchWriteRadix(b *testing.B, write func(*big.Int, uint32, []byte) (string, error)) {
	args := firstGood(b, "radix")
	v, base, out := bigOf(args[0]), baseOf(args[1]), make([]byte, 256)
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		if _, err := write(v, base, out); err != nil {
			b.Fatal(err)
		}
	}
}

func BenchmarkParseCardinalGo(b *testing.B)  { benchParseCardinal(b, numconv.ParseCardinal) }
func BenchmarkParseCardinalCgo(b *testing.B) { benchParseCardinal(b, ParseCardinal) }
func BenchmarkWriteRadixGo(b *testing.B)     { benchWriteRadix(b, numconv.WriteRadix) }
func BenchmarkWriteRadixCgo(b *testing.B)    { benchWriteRadix(b, WriteRadix) }
