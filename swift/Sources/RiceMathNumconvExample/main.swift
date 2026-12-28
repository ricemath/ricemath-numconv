import RiceMathNumconv

do {
    print(try Numconv.writeRoman(1994))
    print(try Numconv.writeCardinal(-121))
    print(try Numconv.parseRadix("-FF", base: 16))
    print(try Numconv.bestFraction(3.141592653589793, maxDenominator: 10))
} catch {
    print("error: \(error)")
}
