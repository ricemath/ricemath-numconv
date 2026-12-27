//go:build cgo

package numconvcgo_test

import (
	"fmt"
	"math/big"

	numconvcgo "ricemath.com/numconv/cgo"
)

func Example_fractionFunctions() {
	show := func(f numconvcgo.Fraction, err error) {
		if err != nil {
			fmt.Println(err)
			return
		}
		fmt.Printf("%s/%s\n", f.Num, f.Den)
	}
	show(numconvcgo.DecimalTextToFraction("-0.75"))
	show(numconvcgo.FloatToFractionExact(0.5))
	show(numconvcgo.BestFractionExact(big.NewInt(3), big.NewInt(8), 4))
	show(numconvcgo.BestFraction(0.5, 2))
	show(numconvcgo.BestFractionText("0.5", 2))
	m, err := numconvcgo.NearestFractionOf(1.5, 2)
	fmt.Println(m.Whole, m.Num, m.Den, err)
	fmt.Println(numconvcgo.NearestFractionError(0.5, 2))
	fmt.Println(numconvcgo.WriteMixed(big.NewInt(5), big.NewInt(2)))
	fmt.Println(numconvcgo.WriteFraction(big.NewInt(2), big.NewInt(4)))
	show(numconvcgo.ParseFraction("2½"))
	fmt.Println(numconvcgo.IsTerminatingDecimal(big.NewInt(8)))
	fmt.Println(numconvcgo.DecimalDigitsNeeded(big.NewInt(8)))
	fmt.Println(numconvcgo.FractionToDecimalText(big.NewInt(1), big.NewInt(8), 2, numconvcgo.HalfEven))
	fmt.Println(numconvcgo.WriteFeetInches(18.5, 2))
	// Output:
	// -3/4
	// 1/2
	// 1/3
	// 1/2
	// 1/2
	// 1 1 2 <nil>
	// 0 <nil>
	// 2 1/2 <nil>
	// 1/2 <nil>
	// 5/2
	// true
	// 3 <nil>
	// 0.12 false <nil>
	// 1' 6 1/2" <nil>
}
