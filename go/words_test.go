package numconv

import (
	"bytes"
	"errors"
	"math/big"
	"os"
	"os/exec"
	"path/filepath"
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
		data, err := os.ReadFile(filepath.Clean("../src/" + f + ".rs"))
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
	have := make([]string, 0, len(ports))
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

// wheelCheck reads the Python program of the wheel checks from tests/shared_workflows.rs.
func wheelCheck(t *testing.T) string {
	t.Helper()
	data, err := os.ReadFile("../tests/shared_workflows.rs")
	if err != nil {
		t.Fatal(err)
	}
	m := regexp.MustCompile("(?s)WHEEL_CHECK: &str = r#\"(.*?)\"#;").FindSubmatch(data)
	if m == nil {
		t.Fatal("no WHEEL_CHECK in tests/shared_workflows.rs")
	}
	return string(m[1])
}

// pythonCommand gives a command for Python with the name from the choice.
func pythonCommand(second bool, extra []string) *exec.Cmd {
	cmd := exec.Command("python3", "-I", "-")
	if second {
		cmd = exec.Command("python", "-I", "-")
	}
	cmd.Args = append(cmd.Args, extra...)
	return cmd
}

// python gives a command for the first Python of version 3.10 or later, or nil.
func python(extra ...string) *exec.Cmd {
	for _, second := range []bool{false, true} {
		check := pythonCommand(second, nil)
		check.Stdin = strings.NewReader("import sys; sys.exit(sys.version_info < (3, 10))")
		if check.Run() == nil {
			return pythonCommand(second, extra)
		}
	}
	return nil
}

func wheelCase(t *testing.T, name string) {
	t.Helper()
	root, err := filepath.Abs("..")
	if err != nil {
		t.Fatal(err)
	}
	cmd := python(root, name)
	if cmd == nil {
		t.Skip("Python 3.10 or later is required for repository wheel tests")
	}
	cmd.Stdin = strings.NewReader(wheelCheck(t))
	out, err := cmd.CombinedOutput()
	if err != nil {
		t.Fatalf("%v\n%s", err, out)
	}
}

func TestStagedLibraryUsedWhenTargetReleaseHasNone(t *testing.T) { wheelCase(t, "staged") }

func TestTargetReleaseUsedWithoutStagedLibrary(t *testing.T) { wheelCase(t, "fallback") }

func TestStagedLibraryTakesPrecedence(t *testing.T) { wheelCase(t, "precedence") }

func TestPresentErrorWhenNoLibrary(t *testing.T) { wheelCase(t, "missing") }

func TestWheelFromStagedCopyHoldsOneLibraryAndCallsOneFunction(t *testing.T) {
	wheelCase(t, "isolated")
}

func readRepo(t *testing.T, path string) string {
	t.Helper()
	data, err := os.ReadFile(filepath.Clean("../" + path))
	if err != nil {
		t.Fatal(err)
	}
	return string(data)
}

func TestReleaseAndWheelWorkflowsCallSharedWorkflows(t *testing.T) {
	pin := "cf8d8115f098bbce09c3b430c688cb653932723a"
	release := readRepo(t, ".github/workflows/release-ci.yml")
	wheels := readRepo(t, ".github/workflows/wheels.yml")
	for text, workflow := range map[string]string{release: "platform-tests", wheels: "platform-wheels"} {
		tags := "tags: ['v*']"
		if workflow == "platform-wheels" {
			tags = "tags: ['py-v*']"
		}
		for _, want := range []string{
			"uses: ricemath/ricemath-beams/.github/workflows/" + workflow + ".yml@" + pin,
			tags, "workflow_dispatch:", "c-library-package: ricemath-numconv-capi",
		} {
			if !strings.Contains(text, want) {
				t.Fatalf("%s: missing %s", workflow, want)
			}
		}
	}
	for _, want := range []string{"crate-name: ricemath-numconv", "wasm-package: ricemath-numconv-wasm"} {
		if !strings.Contains(release, want) {
			t.Fatalf("missing %s", want)
		}
	}
	for _, want := range []string{
		"python-package: pyrmathnumconv", "package-kind: ctypes", "library-stem: ricemath_numconv_capi",
		"c-library-dir: capi", "test-command: python -I -m unittest discover -s python/tests -v",
	} {
		if !strings.Contains(wheels, want) {
			t.Fatalf("missing %s", want)
		}
	}
	for _, want := range []string{"needs: platform-wheels", "environment: pypi", "id-token: write", "if: startsWith(github.ref, 'refs/tags/py-v')"} {
		if !strings.Contains(wheels, want) {
			t.Fatalf("wheels publish job: missing %s", want)
		}
	}
}

func TestTextFilesUseLFAndLibrariesAreBinary(t *testing.T) {
	attributes := readRepo(t, ".gitattributes")
	if !slices.Contains(strings.Split(attributes, "\n"), "* text=auto eol=lf") {
		t.Fatal("no eol rule")
	}
	for _, ext := range []string{"so", "dylib", "dll", "whl", "png"} {
		if !strings.Contains(attributes, "*."+ext+" binary") {
			t.Fatalf("%s is not binary", ext)
		}
	}
	out, err := exec.Command("git", "-C", "..", "check-attr", "eol", "--", "python/build_backend.py").Output()
	if err != nil {
		t.Skip("git is required to check repository checkout attributes")
	}
	if !strings.Contains(string(out), "eol: lf") {
		t.Fatalf("eol attribute: %s", out)
	}
}
