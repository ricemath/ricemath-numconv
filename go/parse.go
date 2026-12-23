package numconv

import (
	"math/big"
	"strings"
)

var cardinalScales = [12]string{
	"thousand", "million", "billion", "trillion", "quadrillion", "quintillion",
	"sextillion", "septillion", "octillion", "nonillion", "decillion", "undecillion",
}

var smallWords = [19]string{
	"one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten",
	"eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen",
	"eighteen", "nineteen",
}

var tensWords = map[string]int{
	"twenty": 20, "thirty": 30, "forty": 40, "fifty": 50,
	"sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90,
}

func invalidText(reason string) error { return &InvalidInputError{Name: "text", Reason: reason} }

func parseOverflow() error { return &OverflowError{Function: "parse_cardinal"} }

// smallValue reads a positive word below twenty; 0 means no match.
func smallValue(text string) int {
	for i, w := range smallWords {
		if w == text {
			return i + 1
		}
	}
	return 0
}

// belowHundred reads a tens word with an optional hyphen and a unit from one to nine.
func belowHundred(text string) int {
	if v := smallValue(text); v != 0 {
		return v
	}
	tens, unit, hyphen := strings.Cut(text, "-")
	value := tensWords[tens]
	if value == 0 {
		return 0
	}
	if !hyphen {
		return value
	}
	if u := smallValue(unit); u != 0 && u < 10 {
		return value + u
	}
	return 0
}

type wordReader struct {
	words []string
	pos   int
}

func (r *wordReader) next() (string, bool) {
	if r.pos >= len(r.words) {
		return "", false
	}
	r.pos++
	return r.words[r.pos-1], true
}

func (r *wordReader) peek() (string, bool) {
	if r.pos >= len(r.words) {
		return "", false
	}
	return r.words[r.pos], true
}

// readGroup reads a nonzero group from one to nine hundred ninety-nine.
func readGroup(r *wordReader) (int, error) {
	w, _ := r.next()
	first := belowHundred(w)
	if first == 0 {
		return 0, invalidText("each group must start with a lowercase number from one to ninety-nine; use hyphens")
	}
	if p, ok := r.peek(); !ok || p != "hundred" {
		return first, nil
	}
	if first > 9 {
		return 0, invalidText("hundred must follow one to nine")
	}
	r.next()
	hundreds := first * 100
	if p, ok := r.peek(); ok {
		if rest := belowHundred(p); rest != 0 {
			r.next()
			return hundreds + rest, nil
		}
	}
	return hundreds, nil
}

// scalePlace reads a scale word as a power of one thousand; nil means no match.
func scalePlace(text string) *big.Int {
	value := big.NewInt(1000)
	for _, name := range cardinalScales {
		if text == name {
			return value
		}
		value = new(big.Int).Mul(value, big.NewInt(1000))
	}
	return nil
}

// ParseCardinal reads English number words and gives the number, for example
// "minus one hundred twenty-one" gives -121. It reads exactly the form that
// [WriteCardinal] writes: lowercase short scale names through undecillion,
// single spaces, hyphens in compound tens and an optional "minus " prefix.
// It does not accept "and", extra zero groups or "minus zero".
//
// Formula: the sum of group * 1000^k, taken with the sign of the prefix.
// Each step is checked against the range of a signed 128-bit integer. The
// result is a pure number: it has no unit.
//
// Errors: *InvalidInputError with name "text" for nonstandard text, and
// *OverflowError with function "parse_cardinal" if the value does not fit in
// 128 signed bits.
func ParseCardinal(text string) (*big.Int, error) {
	if text == "zero" {
		return new(big.Int), nil
	}
	negative := strings.HasPrefix(text, "minus ")
	text = strings.TrimPrefix(text, "minus ")
	r := &wordReader{words: strings.Split(text, " ")}
	var previous *big.Int
	total := new(big.Int)
	for {
		value, err := readGroup(r)
		if err != nil {
			return nil, err
		}
		word, more := r.next()
		if !more {
			total.Sub(total, big.NewInt(int64(value)))
			break
		}
		place := scalePlace(word)
		if place == nil {
			return nil, invalidText("a group must end or precede a short scale name; use single spaces and no and")
		}
		if previous != nil && place.Cmp(previous) >= 0 {
			return nil, invalidText("scale names must be unique and decrease")
		}
		previous = place
		term := new(big.Int).Mul(big.NewInt(int64(value)), place)
		if total.Sub(total, term); !fitsI128(total) {
			return nil, parseOverflow()
		}
		if _, ok := r.peek(); !ok {
			break
		}
	}
	if !negative {
		total.Neg(total)
	}
	if !fitsI128(total) {
		return nil, parseOverflow()
	}
	return total, nil
}
