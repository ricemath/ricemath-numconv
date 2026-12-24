package numconv

import "testing"

// TestLicenceFiles wants the licence files and the notice in go/ to equal the files of the root,
// and the module path to be ricemath.com/numconv.
func TestLicenceFiles(t *testing.T) {
	for _, name := range []string{"LICENSE-MIT", "LICENSE-APACHE", "NOTICE"} {
		if readText(t, name) != readText(t, "../"+name) {
			t.Errorf("go/%s differs from the file of the root", name)
		}
	}
	const want = "module ricemath.com/numconv\n"
	if got := readText(t, "go.mod"); len(got) < len(want) || got[:len(want)] != want {
		t.Errorf("go.mod has a wrong module path: %q", got)
	}
}
