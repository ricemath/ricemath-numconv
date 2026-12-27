import CRiceMathNumconv

/// The kind of a failure that the C library reports.
public enum NumconvErrorKind: Int, Sendable {
    /// The input is not valid.
    case invalid = 1
    /// A buffer was too small.
    case length = 2
    /// A value does not fit the type or the range.
    case overflow = 3
    /// A required pointer was null.
    case null = 4
    /// An internal fault.
    case `internal` = 5
}

/// The error that every failed call throws.
public struct NumconvError: Error, Sendable, Equatable, CustomStringConvertible {
    /// The kind of the error.
    public let kind: NumconvErrorKind
    /// The name of the argument at fault.
    public let argument: String
    /// The reason, in words.
    public let reason: String
    /// The expected size, or 0.
    public let expected: Int
    /// The size found, or 0.
    public let found: Int

    public var description: String { "\(kind) \(argument) \(reason)" }
}

/// A fraction in lowest terms.
public struct Fraction: Sendable, Equatable {
    /// The signed numerator.
    public let numerator: Int128
    /// The denominator, 1 or more.
    public let denominator: UInt128
    public init(numerator: Int128, denominator: UInt128) {
        self.numerator = numerator
        self.denominator = denominator
    }
}

/// A whole part and a fraction. It is not reduced.
public struct Parts: Sendable, Equatable {
    /// The whole part.
    public let whole: Int128
    /// The numerator, with the sign of the value.
    public let numerator: Int128
    /// The denominator.
    public let denominator: UInt128
}

/// A decimal text and a flag that tells if no digit was lost.
public struct DecimalText: Sendable, Equatable {
    /// The decimal text.
    public let text: String
    /// True when no digit was lost.
    public let exact: Bool
}

/// How a decimal text rounds the last digit.
public enum Rounding: UInt32, Sendable {
    /// Ties go to the even digit.
    case halfEven = 0
    /// Ties go away from zero.
    case halfUp = 1
    /// The extra digits are cut off.
    case towardZero = 2
}

private func rmI128(_ v: Int128) -> RmI128 {
    RmI128(high: Int64(truncatingIfNeeded: v >> 64), low: UInt64(truncatingIfNeeded: v))
}

private func rmU128(_ v: UInt128) -> RmU128 {
    RmU128(high: UInt64(truncatingIfNeeded: v >> 64), low: UInt64(truncatingIfNeeded: v))
}

private func int128(_ r: RmI128) -> Int128 {
    (Int128(r.high) << 64) | Int128(r.low)
}

private func uint128(_ r: RmU128) -> UInt128 {
    (UInt128(r.high) << 64) | UInt128(r.low)
}

private func detailText(_ pointer: UnsafePointer<UInt8>?, _ length: Int) -> String {
    guard let pointer, length > 0 else { return "" }
    return String(decoding: UnsafeBufferPointer(start: pointer, count: length), as: UTF8.self)
}

private func failure(_ status: Int32, _ d: RmDetail) -> NumconvError {
    let kind = NumconvErrorKind(rawValue: Int(status)) ?? .internal
    return NumconvError(
        kind: kind,
        argument: detailText(d.argument, d.argument_len),
        reason: detailText(d.reason, d.reason_len),
        expected: d.expected,
        found: d.found
    )
}

private func overflow(_ argument: String, _ reason: String) -> NumconvError {
    NumconvError(kind: .overflow, argument: argument, reason: reason, expected: 0, found: 0)
}

private typealias WriteCall = (
    UnsafeMutablePointer<UInt8>?, Int, UnsafeMutablePointer<Int>, UnsafeMutablePointer<RmDetail>
) -> Int32

/// Calls a text writer in two passes: the size first, then the bytes.
private func writeText(_ call: WriteCall) throws -> String {
    var detail = RmDetail()
    var needed = 0
    var status = call(nil, 0, &needed, &detail)
    if status != 0 { throw failure(status, detail) }
    let length = needed
    var buffer = [UInt8](repeating: 0, count: max(length, 1))
    status = buffer.withUnsafeMutableBufferPointer { call($0.baseAddress, length, &needed, &detail) }
    if status != 0 { throw failure(status, detail) }
    return String(decoding: buffer[0..<length], as: UTF8.self)
}

/// Gives the bytes of a text to a C call. An empty text gets a valid pointer and length 0.
private func withBytes<T>(_ text: String, _ body: (UnsafePointer<UInt8>, Int) throws -> T) rethrows -> T {
    let bytes = Array(text.utf8)
    if bytes.isEmpty {
        let one: [UInt8] = [0]
        return try one.withUnsafeBufferPointer { try body($0.baseAddress!, 0) }
    }
    return try bytes.withUnsafeBufferPointer { try body($0.baseAddress!, bytes.count) }
}

private func readFraction(
    _ call: (UnsafeMutablePointer<RmI128>, UnsafeMutablePointer<RmU128>, UnsafeMutablePointer<RmDetail>) -> Int32
) throws -> Fraction {
    var detail = RmDetail()
    var n = RmI128()
    var d = RmU128()
    let status = call(&n, &d, &detail)
    if status != 0 { throw failure(status, detail) }
    return Fraction(numerator: int128(n), denominator: uint128(d))
}

private func readInteger(
    _ call: (UnsafeMutablePointer<RmI128>, UnsafeMutablePointer<RmDetail>) -> Int32
) throws -> Int128 {
    var detail = RmDetail()
    var out = RmI128()
    let status = call(&out, &detail)
    if status != 0 { throw failure(status, detail) }
    return int128(out)
}

private func baseValue(_ base: Int) throws -> UInt32 {
    guard let b = UInt32(exactly: base) else { throw overflow("base", "base must fit 32 bits") }
    return b
}

/// Swift layer over the C library. A failed call throws ``NumconvError``.
/// All integer values and bases have no units. A length is in inches.
public enum Numconv {
    /// Writes `value` (1 to 3999) as a standard Roman numeral.
    public static func writeRoman(_ value: Int) throws -> String {
        guard let v = UInt16(exactly: value) else { throw overflow("value", "value must fit 16 bits") }
        return try writeText { rm_numconv_write_roman(v, $0, $1, $2, $3) }
    }

    /// Reads a strict standard Roman numeral.
    public static func parseRoman(_ text: String) throws -> Int {
        var detail = RmDetail()
        var out: UInt16 = 0
        let status = withBytes(text) { rm_numconv_parse_roman($0, $1, &out, &detail) }
        if status != 0 { throw failure(status, detail) }
        return Int(out)
    }

    /// Writes a signed 128-bit `value` as an English name.
    public static func writeCardinal(_ value: Int128) throws -> String {
        let v = rmI128(value)
        return try writeText { rm_numconv_write_cardinal(v, $0, $1, $2, $3) }
    }

    /// Reads the exact English form that ``writeCardinal(_:)`` writes.
    public static func parseCardinal(_ text: String) throws -> Int128 {
        try readInteger { out, detail in withBytes(text) { rm_numconv_parse_cardinal($0, $1, out, detail) } }
    }

    /// Writes an unsigned 128-bit `value` as an English ordinal name.
    public static func writeOrdinal(_ value: UInt128) throws -> String {
        let v = rmU128(value)
        return try writeText { rm_numconv_write_ordinal(v, $0, $1, $2, $3) }
    }

    /// Writes an unsigned 128-bit `value` as ordinal digits, such as `21st`.
    public static func writeOrdinalNumber(_ value: UInt128) throws -> String {
        let v = rmU128(value)
        return try writeText { rm_numconv_write_ordinal_number(v, $0, $1, $2, $3) }
    }

    /// Writes a signed 128-bit `value` in `base` 2 to 36.
    public static func writeRadix(_ value: Int128, base: Int = 10) throws -> String {
        let v = rmI128(value)
        let b = try baseValue(base)
        return try writeText { rm_numconv_write_radix(v, b, $0, $1, $2, $3) }
    }

    /// Reads digits in `base` 2 to 36.
    public static func parseRadix(_ text: String, base: Int = 10) throws -> Int128 {
        let b = try baseValue(base)
        return try readInteger { out, detail in withBytes(text) { rm_numconv_parse_radix($0, $1, b, out, detail) } }
    }

    /// Writes a signed 128-bit `value` in base minus `base`. `base` is 2 to 36.
    public static func writeNegativeRadix(_ value: Int128, base: Int) throws -> String {
        let v = rmI128(value)
        let b = try baseValue(base)
        return try writeText { rm_numconv_write_negative_radix(v, b, $0, $1, $2, $3) }
    }

    /// Reads digits in base minus `base`.
    public static func parseNegativeRadix(_ text: String, base: Int) throws -> Int128 {
        let b = try baseValue(base)
        return try readInteger { out, detail in
            withBytes(text) { rm_numconv_parse_negative_radix($0, $1, b, out, detail) }
        }
    }

    /// Writes a signed 128-bit `value` in balanced ternary with the digits `-`, `0` and `+`.
    public static func writeBalancedTernary(_ value: Int128) throws -> String {
        let v = rmI128(value)
        return try writeText { rm_numconv_write_balanced_ternary(v, $0, $1, $2, $3) }
    }

    /// Reads balanced ternary.
    public static func parseBalancedTernary(_ text: String) throws -> Int128 {
        try readInteger { out, detail in withBytes(text) { rm_numconv_parse_balanced_ternary($0, $1, out, detail) } }
    }

    /// Gives the exact value of a decimal `text` such as `1.50`.
    public static func decimalTextToFraction(_ text: String) throws -> Fraction {
        try readFraction { n, d, detail in withBytes(text) { rm_numconv_decimal_text_to_fraction($0, $1, n, d, detail) } }
    }

    /// Gives the exact value of a `Double`.
    public static func floatToFractionExact(_ x: Double) throws -> Fraction {
        try readFraction { rm_numconv_float_to_fraction_exact(x, $0, $1, $2) }
    }

    /// Gives the exact value of a `Float`.
    public static func floatToFractionExact(_ x: Float) throws -> Fraction {
        try floatToFractionExact(Double(x))
    }

    /// Gives the nearest fraction to `x` with a denominator of at most `maxDenominator`.
    public static func bestFraction(_ x: Double, maxDenominator: UInt64) throws -> Fraction {
        try readFraction { rm_numconv_best_fraction(x, maxDenominator, $0, $1, $2) }
    }

    /// Gives the nearest fraction to a `Float` `x`.
    public static func bestFraction(_ x: Float, maxDenominator: UInt64) throws -> Fraction {
        try bestFraction(Double(x), maxDenominator: maxDenominator)
    }

    /// Gives the nearest fraction to an exact fraction, with a denominator of at most `maxDenominator`.
    public static func bestFractionExact(numerator: Int128, denominator: UInt128, maxDenominator: UInt64) throws
        -> Fraction
    {
        let n = rmI128(numerator)
        let d = rmU128(denominator)
        return try readFraction { rm_numconv_best_fraction_exact(n, d, maxDenominator, $0, $1, $2) }
    }

    /// Gives the nearest fraction to a decimal `text`, with a denominator of at most `maxDenominator`.
    public static func bestFractionText(_ text: String, maxDenominator: UInt64) throws -> Fraction {
        try readFraction { n, d, detail in
            withBytes(text) { rm_numconv_best_fraction_text($0, $1, maxDenominator, n, d, detail) }
        }
    }

    /// Gives the whole part and the fraction of `x` over `denominator`. It does not reduce.
    public static func nearestFractionOf(_ x: Double, denominator: UInt64) throws -> Parts {
        var detail = RmDetail()
        var w = RmI128()
        var n = RmI128()
        var d = RmU128()
        let status = rm_numconv_nearest_fraction_of(x, denominator, &w, &n, &d, &detail)
        if status != 0 { throw failure(status, detail) }
        return Parts(whole: int128(w), numerator: int128(n), denominator: uint128(d))
    }

    /// Gives the whole part and the fraction of a `Float` `x` over `denominator`.
    public static func nearestFractionOf(_ x: Float, denominator: UInt64) throws -> Parts {
        try nearestFractionOf(Double(x), denominator: denominator)
    }

    /// Gives the signed error of the fraction that ``nearestFractionOf(_:denominator:)`` gives.
    public static func nearestFractionError(_ x: Double, denominator: UInt64) throws -> Double {
        var detail = RmDetail()
        var out = 0.0
        let status = rm_numconv_nearest_fraction_error(x, denominator, &out, &detail)
        if status != 0 { throw failure(status, detail) }
        return out
    }

    /// Gives the signed error for a `Float` `x`, as a `Double`.
    public static func nearestFractionError(_ x: Float, denominator: UInt64) throws -> Double {
        try nearestFractionError(Double(x), denominator: denominator)
    }

    /// Writes a mixed number such as `133 15/26`.
    public static func writeMixed(numerator: Int128, denominator: UInt128) throws -> String {
        let n = rmI128(numerator)
        let d = rmU128(denominator)
        return try writeText { rm_numconv_write_mixed(n, d, $0, $1, $2, $3) }
    }

    /// Writes a fraction such as `37/16`.
    public static func writeFraction(numerator: Int128, denominator: UInt128) throws -> String {
        let n = rmI128(numerator)
        let d = rmU128(denominator)
        return try writeText { rm_numconv_write_fraction(n, d, $0, $1, $2, $3) }
    }

    /// Reads `37/16` or `2 5/16`.
    public static func parseFraction(_ text: String) throws -> Fraction {
        try readFraction { n, d, detail in withBytes(text) { rm_numconv_parse_fraction($0, $1, n, d, detail) } }
    }

    /// Tells if the decimal form of 1 over `denominator` is finite.
    public static func isTerminatingDecimal(_ denominator: UInt128) throws -> Bool {
        var detail = RmDetail()
        var out: UInt8 = 0
        let status = rm_numconv_is_terminating_decimal(rmU128(denominator), &out, &detail)
        if status != 0 { throw failure(status, detail) }
        return out != 0
    }

    /// Gives the number of digits of a finite decimal form.
    public static func decimalDigitsNeeded(_ denominator: UInt128) throws -> Int {
        var detail = RmDetail()
        var out: UInt32 = 0
        let status = rm_numconv_decimal_digits_needed(rmU128(denominator), &out, &detail)
        if status != 0 { throw failure(status, detail) }
        return Int(out)
    }

    /// Writes a fraction as decimal text with `digits` digits after the point.
    public static func fractionToDecimalText(
        numerator: Int128, denominator: UInt128, digits: Int, rounding: Rounding = .halfEven
    ) throws -> DecimalText {
        guard let digitCount = UInt32(exactly: digits) else { throw overflow("digits", "digits must fit 32 bits") }
        let n = rmI128(numerator)
        let d = rmU128(denominator)
        var exact: UInt8 = 0
        let text = try writeText { out, size, needed, detail in
            rm_numconv_fraction_to_decimal_text(n, d, digitCount, rounding.rawValue, out, size, needed, &exact, detail)
        }
        return DecimalText(text: text, exact: exact != 0)
    }

    /// Writes `totalInches` as feet and inches with a fraction of `denominator`, such as `5' 3 7/16"`.
    public static func writeFeetInches(_ totalInches: Double, denominator: UInt64) throws -> String {
        try writeText { rm_numconv_write_feet_inches(totalInches, denominator, $0, $1, $2, $3) }
    }

    /// Writes a `Float` length in inches as feet and inches.
    public static func writeFeetInches(_ totalInches: Float, denominator: UInt64) throws -> String {
        try writeFeetInches(Double(totalInches), denominator: denominator)
    }
}
