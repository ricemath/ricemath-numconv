package numconv

import (
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

func readText(t *testing.T, path string) string {
	t.Helper()
	data, err := os.ReadFile(filepath.Clean(path))
	if err != nil {
		t.Fatal(err)
	}
	return string(data)
}

// markedParts returns the code between each docs:start and docs:end line,
// with the indentation removed, and the Output lines of the examples.
func markedParts(t *testing.T, source string) (parts, output []string) {
	t.Helper()
	var cur []string
	inside := false
	inOutput := false
	for _, line := range strings.Split(source, "\n") {
		trimmed := strings.TrimSpace(line)
		switch {
		case trimmed == "// docs:start":
			inside = true
			cur = cur[:0]
		case trimmed == "// docs:end":
			inside = false
			parts = append(parts, strings.Join(cur, "\n"))
		case inside:
			cur = append(cur, strings.TrimPrefix(line, "\t"))
		case trimmed == "// Output:":
			inOutput = true
		case inOutput && strings.HasPrefix(trimmed, "// "):
			output = append(output, strings.TrimPrefix(trimmed, "// "))
		default:
			inOutput = false
		}
	}
	if len(parts) != 2 {
		t.Fatalf("want 2 marked parts, found %d", len(parts))
	}
	return parts, output
}

func TestDocsGoHoldsTheExample(t *testing.T) {
	doc := readText(t, "../docs/go.md")
	parts, output := markedParts(t, readText(t, "example_test.go"))
	blocks := regexp.MustCompile("(?s)```go\n(.*?)```").FindAllStringSubmatch(doc, -1)
	for _, part := range parts {
		found := false
		for _, block := range blocks {
			if strings.Contains(block[1], part+"\n") {
				found = true
			}
		}
		if !found {
			t.Errorf("docs/go.md has no go block with the code:\n%s", part)
		}
	}
	const marker = "<!-- expected output of go/example_test.go -->"
	_, after, ok := strings.Cut(doc, marker)
	if !ok {
		t.Fatal("docs/go.md has no output marker")
	}
	block := regexp.MustCompile("(?s)```text\n(.*?)```").FindStringSubmatch(after)
	if block == nil {
		t.Fatal("no text block after the marker")
	}
	got := strings.Split(strings.TrimRight(block[1], "\n"), "\n")
	for i := range max(len(got), len(output)) {
		var have, want string
		if i < len(got) {
			have = got[i]
		}
		if i < len(output) {
			want = output[i]
		}
		if have != want {
			t.Errorf("output line %d: docs/go.md has %q, the example has %q", i+1, have, want)
		}
	}
}

func TestDocsGoNamesEveryFunction(t *testing.T) {
	doc := readText(t, "../docs/go.md")
	names := []string{
		"WriteRoman", "ParseRoman", "WriteCardinal", "WriteOrdinal",
		"WriteOrdinalNumber", "ParseCardinal", "WriteRadix", "ParseRadix",
		"WriteNegativeRadix", "ParseNegativeRadix", "WriteBalancedTernary",
		"ParseBalancedTernary", "DecimalTextToFraction", "FloatToFractionExact",
		"BestFraction", "BestFractionExact", "BestFractionText",
		"NearestFractionOf", "NearestFractionError", "WriteMixed",
		"WriteFraction", "ParseFraction", "IsTerminatingDecimal",
		"DecimalDigitsNeeded", "FractionToDecimalText", "WriteFeetInches",
	}
	for _, name := range names {
		if !strings.Contains(doc, "### `"+name+"`") {
			t.Errorf("docs/go.md has no section for %s", name)
		}
	}
}
