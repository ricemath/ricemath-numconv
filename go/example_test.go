package numconv_test

import (
	"errors"
	"fmt"

	numconv "github.com/ricemath/ricemath-numconv/go"
)

func ExampleParseCardinal() {
	// docs:start
	value, err := numconv.ParseCardinal("minus one hundred twenty-one")
	if err != nil {
		fmt.Println("error:", err)
		return
	}
	fmt.Printf("value = %s\n", value.String())
	// docs:end

	// Output:
	// value = -121
}

func Example_errors() {
	// docs:start
	_, err := numconv.ParseRoman("IIII")
	var bad *numconv.InvalidInputError
	fmt.Printf("is invalid input: %t\n", errors.Is(err, numconv.ErrInvalidInput))
	if errors.As(err, &bad) {
		fmt.Printf("name = %s\n", bad.Name)
		fmt.Printf("text = %s\n", err.Error())
	}
	// docs:end

	// Output:
	// is invalid input: true
	// name = text
	// text = text: must be a standard Roman numeral from I to MMMCMXCIX
}
