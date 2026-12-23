package numconv

import (
	"io"
	"strings"
)

type romanPart struct {
	size uint16
	text string
}

var romanParts = [13]romanPart{
	{1000, "M"},
	{900, "CM"},
	{500, "D"},
	{400, "CD"},
	{100, "C"},
	{90, "XC"},
	{50, "L"},
	{40, "XL"},
	{10, "X"},
	{9, "IX"},
	{5, "V"},
	{4, "IV"},
	{1, "I"},
}

// WriteRoman writes value as a Roman numeral in upper case, for example
// "MCMXCIV" for 1994.
//
// Formula: the greedy method. It takes the largest part of a fixed table as
// often as it fits. The value is a pure number: it has no unit.
//
// Errors: *InvalidInputError with name "value" when value is 0 or above 3999,
// and *WriteError when out reports an error.
func WriteRoman(value uint16, out io.Writer) error {
	if value < 1 || value > 3999 {
		return &InvalidInputError{Name: "value", Reason: "must be from 1 to 3999"}
	}
	rest := value
	for _, p := range romanParts {
		for rest >= p.size {
			if _, err := io.WriteString(out, p.text); err != nil {
				return &WriteError{}
			}
			rest -= p.size
		}
	}
	return nil
}

// ParseRoman gives the value of a Roman numeral in upper case. Only the
// standard form is accepted: "IIII" and "IC" are errors.
//
// Formula: it adds up the parts, writes the sum again with [WriteRoman] and
// compares the two texts. The value is a pure number: it has no unit.
//
// Errors: *InvalidInputError with name "text" when text is not the standard
// form of a number from 1 to 3999.
func ParseRoman(text string) (uint16, error) {
	invalid := &InvalidInputError{
		Name:   "text",
		Reason: "must be a standard Roman numeral from I to MMMCMXCIX",
	}
	rest := text
	var value uint16
	for _, p := range romanParts {
		for strings.HasPrefix(rest, p.text) {
			rest = rest[len(p.text):]
			if value > ^uint16(0)-p.size {
				return 0, invalid
			}
			value += p.size
		}
	}
	var sb strings.Builder
	if err := WriteRoman(value, &sb); err != nil {
		return 0, invalid
	}
	if rest != "" || sb.String() != text {
		return 0, invalid
	}
	return value, nil
}
