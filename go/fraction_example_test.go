package numconv_test

import (
	"fmt"
	"math"

	numconv "ricemath.com/numconv"
)

func ExampleBestFraction() {
	f, err := numconv.BestFraction(math.Pi, 10)
	if err != nil {
		fmt.Println("error:", err)
		return
	}
	fmt.Printf("%s/%s\n", f.Num, f.Den)
	// Output:
	// 22/7
}
