package numconv

import (
	"math/big"
	"strings"
)

var smallNames = [20]string{
	"zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine",
	"ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen",
	"seventeen", "eighteen", "nineteen",
}

var tensNames = [10]string{"", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"}

var specialOrdinals = map[string]string{
	"one": "first", "two": "second", "three": "third", "five": "fifth",
	"eight": "eighth", "nine": "ninth", "twelve": "twelfth",
}

type emitter func(string)

func emitWord(text string, ordinal bool, emit emitter) {
	if !ordinal {
		emit(text)
		return
	}
	if s, ok := specialOrdinals[text]; ok {
		emit(s)
	} else if stem, ok := strings.CutSuffix(text, "y"); ok {
		emit(stem)
		emit("ieth")
	} else {
		emit(text)
		emit("th")
	}
}

// emitGroup writes a group from 1 to 999.
func emitGroup(value int, ordinal bool, emit emitter) {
	if value >= 100 {
		emit(smallNames[value/100])
		emit(" ")
		value %= 100
		emitWord("hundred", ordinal && value == 0, emit)
		if value == 0 {
			return
		}
		emit(" ")
	}
	if value >= 20 {
		emitWord(tensNames[value/10], ordinal && value%10 == 0, emit)
		value %= 10
		if value == 0 {
			return
		}
		emit("-")
	}
	emitWord(smallNames[value], ordinal, emit)
}

// emitNumber writes a value in the groups of one thousand.
func emitNumber(value *big.Int, ordinal bool, emit emitter) {
	var groups [13]int
	rest := new(big.Int).Set(value)
	thousand := big.NewInt(1000)
	rem := new(big.Int)
	for i := range groups {
		rest.DivMod(rest, thousand, rem)
		groups[i] = int(rem.Int64())
	}
	for i := 12; i >= 1; i-- {
		if groups[i] == 0 {
			continue
		}
		emitGroup(groups[i], false, emit)
		emit(" ")
		lowerZero := true
		for _, g := range groups[:i] {
			lowerZero = lowerZero && g == 0
		}
		emitWord(cardinalScales[i-1], ordinal && lowerZero, emit)
		if lowerZero {
			return
		}
		emit(" ")
	}
	emitGroup(groups[0], ordinal, emit)
}

// buffered renders twice: it measures the text, then copies it to out. It
// leaves out unchanged when out is too short.
func buffered(out []byte, render func(emitter)) (string, error) {
	length := 0
	render(func(part string) { length += len(part) })
	if len(out) < length {
		return "", &LengthError{Name: "out", Expected: length, Found: len(out)}
	}
	pos := 0
	render(func(part string) { pos += copy(out[pos:length], part) })
	return string(out[:length]), nil
}

// WriteCardinal writes value in English words in the short scale, without
// "and", for example "minus one hundred twenty-one". It returns the text,
// which is the start of out.
//
// Formula: groups of one thousand, each with its scale name through
// undecillion; "minus " for a negative value. The value is a pure number: it
// has no unit.
//
// Errors: *LengthError with name "out" when out is too short; out stays
// unchanged.
func WriteCardinal(value *big.Int, out []byte) (string, error) {
	if err := checkI128("value", value); err != nil {
		return "", err
	}
	return buffered(out, func(emit emitter) {
		if value.Sign() < 0 {
			emit("minus ")
		}
		emitNumber(new(big.Int).Abs(value), false, emit)
	})
}

// WriteOrdinal writes value as an English ordinal in words, for example
// "twenty-first".
//
// Formula: the cardinal words, with the last word changed to its ordinal
// form. The value is a pure number: it has no unit.
//
// Errors: *InvalidInputError with name "value" when value is outside 0 to
// 2^128-1, and *LengthError with name "out" when out is too short; out stays
// unchanged.
func WriteOrdinal(value *big.Int, out []byte) (string, error) {
	if err := checkU128("value", value); err != nil {
		return "", err
	}
	return buffered(out, func(emit emitter) { emitNumber(value, true, emit) })
}

// WriteOrdinalNumber writes value in digits with an ordinal suffix, for
// example "21st".
//
// Formula: the decimal digits, then "th" for 11 to 13 modulo 100, otherwise
// "st", "nd" or "rd" for a last digit 1, 2 or 3, otherwise "th". The value
// is a pure number: it has no unit.
//
// Errors: *InvalidInputError with name "value" when value is outside 0 to
// 2^128-1, and *LengthError with name "out" when out is too short; out stays
// unchanged.
func WriteOrdinalNumber(value *big.Int, out []byte) (string, error) {
	if err := checkU128("value", value); err != nil {
		return "", err
	}
	digits := value.String()
	last2 := digits[max(0, len(digits)-2):]
	suffix := "th"
	switch {
	case last2 == "11" || last2 == "12" || last2 == "13":
	case digits[len(digits)-1] == '1':
		suffix = "st"
	case digits[len(digits)-1] == '2':
		suffix = "nd"
	case digits[len(digits)-1] == '3':
		suffix = "rd"
	}
	return buffered(out, func(emit emitter) {
		emit(digits)
		emit(suffix)
	})
}
