package numconv

import (
	"errors"
	"fmt"
	"math"
	"math/big"
	"strconv"
	"strings"
	"sync"
	"testing"

	"github.com/ricemath/ricemath-numconv/go/internal/fixture"
)

// fixtureRow is one row of tests/fixtures/values.tsv (the Rust struct Row).
type fixtureRow struct {
	Args  []string
	Error string // empty, or the kind of the error
	Value string // the expected value
	Scale string // the size for an error limit, or empty
}

var (
	tableOnce sync.Once
	table     *fixture.Table
	tableErr  error
)

// loadRows gives the rows of one function, as rows() of tests/common/mod.rs
// does. It fails the test when the function has no row, when a row has no
// argument, when a row has both an error and a value, or when a scale holds
// a ';'.
func loadRows(t testing.TB, function string) []fixtureRow {
	t.Helper()
	tableOnce.Do(func() { table, tableErr = fixture.Read("../tests/fixtures/values.tsv") })
	if tableErr != nil {
		t.Fatal(tableErr)
	}
	cols := map[string]int{}
	for _, name := range []string{"function", "args", "error", "value", "scale"} {
		if cols[name] = table.Col(name); cols[name] < 0 {
			t.Fatalf("values.tsv has no column %s", name)
		}
	}
	var found []fixtureRow
	for _, c := range table.Rows {
		if c[cols["function"]] != function {
			continue
		}
		found = append(found, fixtureRow{
			Args:  strings.Split(c[cols["args"]], ";"),
			Error: c[cols["error"]],
			Value: c[cols["value"]],
			Scale: c[cols["scale"]],
		})
	}
	if len(found) == 0 {
		t.Fatalf("no fixture rows for %s", function)
	}
	for _, r := range found {
		if len(r.Args) == 0 || (r.Error != "" && r.Value != "") || strings.Contains(r.Scale, ";") {
			t.Fatalf("bad fixture row of %s: %+v", function, r)
		}
	}
	return found
}

// list gives the items of a list with commas, as list() of tests/common/mod.rs does.
func list[T any](t testing.TB, text string, parse func(string) (T, error)) []T {
	t.Helper()
	var out []T
	for _, item := range strings.Split(text, ",") {
		if item == "" {
			continue
		}
		v, err := parse(item)
		if err != nil {
			t.Fatalf("list item %q: %v", item, err)
		}
		out = append(out, v)
	}
	return out
}

// reporter is the part of testing.T that the replay uses.
type reporter interface {
	Helper()
	Errorf(format string, args ...any)
}

// replayReport is the result of a replay.
type replayReport struct {
	Rows      int     // the row count
	ErrorRows int     // the rows that expect an error
	Worst     float64 // the worst relative error of a value row
}

// errorKinds maps the error column to the sentinel error.
var errorKinds = map[string]error{
	"invalid":  ErrInvalidInput,
	"length":   ErrLength,
	"overflow": ErrOverflow,
}

// relError gives 0 for equal text, the relative error for two floats, and 1 otherwise.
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

// replayRows calls call for each row. A value row must give no error and a
// value that is equal to the row value, or within tol (relative). An error
// row must give an error of the kind of the row and, for kind invalid, the
// input name wantName (when it is not empty). All failures go in one Errorf
// that starts with "failed rows".
func replayRows(r reporter, rows []fixtureRow, call func(args []string) (string, error), wantName string, tol float64) replayReport {
	r.Helper()
	rep := replayReport{Rows: len(rows)}
	var failed []string
	for _, row := range rows {
		got, err := call(row.Args)
		if row.Error != "" {
			rep.ErrorRows++
			if msg := checkErrorRow(row, err, wantName); msg != "" {
				failed = append(failed, msg)
			}
			continue
		}
		if err != nil {
			failed = append(failed, fmt.Sprintf("%v: unexpected error %v", row.Args, err))
			continue
		}
		e := relError(got, row.Value)
		rep.Worst = max(rep.Worst, e)
		if e > tol {
			failed = append(failed, fmt.Sprintf("%v: got %q, want %q", row.Args, got, row.Value))
		}
	}
	if len(failed) > 0 {
		r.Errorf("failed rows: %d of %d\n%s", len(failed), len(rows), strings.Join(failed[:min(len(failed), 10)], "\n"))
	}
	return rep
}

func checkErrorRow(row fixtureRow, err error, wantName string) string {
	kind, known := errorKinds[row.Error]
	if !known {
		return fmt.Sprintf("%v: unknown error kind %q", row.Args, row.Error)
	}
	if !errors.Is(err, kind) {
		return fmt.Sprintf("%v: got error %v, want kind %s", row.Args, err, row.Error)
	}
	var in *InvalidInputError
	if wantName != "" && errors.As(err, &in) && (in.Name != wantName || in.Reason == "") {
		return fmt.Sprintf("%v: error names %q, want %q", row.Args, in.Name, wantName)
	}
	return ""
}

// replay loads the rows of function and replays them. It logs the report.
func replay(t *testing.T, function, wantName string, call func(args []string) (string, error)) replayReport {
	t.Helper()
	rep := replayRows(t, loadRows(t, function), call, wantName, 0)
	t.Logf("replay %s: rows %d, error rows %d, worst error %g", function, rep.Rows, rep.ErrorRows, rep.Worst)
	return rep
}

// replayInt replays rows whose first argument is an integer and whose value
// is text: the shape of the writers. extra gives the arguments after the first.
func replayInt(t *testing.T, function string, call func(v *big.Int, args []string) (string, error)) replayReport {
	t.Helper()
	return replay(t, function, "", func(args []string) (string, error) {
		return call(bigOf(args[0]), args[1:])
	})
}

// replayText replays rows whose first argument is text: the shape of the parsers.
func replayText(t *testing.T, function, wantName string, call func(text string, args []string) (string, error)) replayReport {
	t.Helper()
	return replay(t, function, wantName, func(args []string) (string, error) {
		return call(args[0], args[1:])
	})
}

func bigOf(s string) *big.Int {
	v, ok := new(big.Int).SetString(s, 10)
	if !ok {
		panic("not an integer: " + s)
	}
	return v
}

func bi(n int64) *big.Int { return big.NewInt(n) }

func baseOf(args []string) uint32 {
	v, err := strconv.ParseUint(args[0], 10, 32)
	if err != nil {
		panic(err)
	}
	return uint32(v)
}

// lcg gives state*6364136223846793005+1 modulo 2^128, the step of the Rust tests.
func lcg(state *big.Int) *big.Int {
	state.Mul(state, big.NewInt(6364136223846793005))
	state.Add(state, big.NewInt(1))
	return state.And(state, maxU128)
}

// asSigned gives the two's complement reading of a 128-bit value.
func asSigned(u *big.Int) *big.Int {
	if u.Cmp(maxI128) > 0 {
		return new(big.Int).Sub(u, new(big.Int).Add(maxU128, bi(1)))
	}
	return new(big.Int).Set(u)
}

var errNone error

type recorder struct{ messages []string }

func (r *recorder) Helper() {}
func (r *recorder) Errorf(format string, args ...any) {
	r.messages = append(r.messages, fmt.Sprintf(format, args...))
}

func TestReplayFailsOnChangedValue(t *testing.T) {
	rows := []fixtureRow{{Args: []string{"1"}, Value: "2.5"}, {Args: []string{"2"}, Value: "10"}}
	exact := func(args []string) (string, error) {
		if args[0] == "1" {
			return "2.5", nil
		}
		return "10", errNone
	}
	rec := &recorder{}
	if rep := replayRows(rec, rows, exact, "", 0); len(rec.messages) != 0 || rep.Rows != 2 || rep.Worst != 0 {
		t.Fatalf("exact function: %v %+v", rec.messages, rep)
	}
	changed := func(args []string) (string, error) {
		s, _ := exact(args)
		o, _ := strconv.ParseFloat(s, 64)
		return strconv.FormatFloat(o*(1+1e-6), 'g', -1, 64), nil
	}
	rec = &recorder{}
	if replayRows(rec, rows, changed, "", 1e-5); len(rec.messages) != 0 {
		t.Fatalf("a tolerance of 1e-5 must accept the change: %v", rec.messages)
	}
	rec = &recorder{}
	rep := replayRows(rec, rows, changed, "", 0)
	if len(rec.messages) != 1 || !strings.HasPrefix(rec.messages[0], "failed rows") || rep.Worst < 9e-7 {
		t.Fatalf("changed function: %v %+v", rec.messages, rep)
	}
}

func TestReplayErrorRowsCheckKindAndName(t *testing.T) {
	rows := []fixtureRow{{Args: []string{"x"}, Error: "invalid"}}
	bad := func([]string) (string, error) { return "", &InvalidInputError{Name: "other", Reason: "r"} }
	rec := &recorder{}
	replayRows(rec, rows, bad, "text", 0)
	if len(rec.messages) != 1 || !strings.HasPrefix(rec.messages[0], "failed rows") {
		t.Fatalf("wrong name must fail: %v", rec.messages)
	}
	rec = &recorder{}
	replayRows(rec, rows, func([]string) (string, error) { return "", &OverflowError{} }, "text", 0)
	if len(rec.messages) != 1 {
		t.Fatalf("wrong kind must fail: %v", rec.messages)
	}
}

func TestReplayHelperRules(t *testing.T) {
	if got := list(t, "1,,2,3", strconv.Atoi); len(got) != 3 || got[2] != 3 {
		t.Fatalf("list: %v", got)
	}
	if rows := loadRows(t, "roman"); len(rows) != 3999 {
		t.Fatalf("roman rows: %d", len(rows))
	}
}
