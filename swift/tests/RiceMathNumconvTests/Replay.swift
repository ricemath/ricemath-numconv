import Foundation
import RiceMathNumconv

/// A failure of a replay row or of a test set-up. A missing file is a failure, never a skip.
struct ReplayFailure: Error, CustomStringConvertible {
    let description: String
    init(_ text: String) { description = text }
}

func require(_ condition: Bool, _ message: @autoclosure () -> String) throws {
    if !condition { throw ReplayFailure(message()) }
}

/// The root of the repository, from the place of this file: swift/tests/RiceMathNumconvTests/.
let repositoryRoot: String = {
    var url = URL(fileURLWithPath: #filePath)
    for _ in 0..<4 { url.deleteLastPathComponent() }
    return url.path
}()

func readRepositoryFile(_ relative: String) throws -> String {
    let path = repositoryRoot + "/" + relative
    guard let text = try? String(contentsOfFile: path, encoding: .utf8) else {
        throw ReplayFailure("cannot read \(path)")
    }
    return text
}

/// The rows of a fixture file, without the comment line and the header line.
func fixtureRows(_ name: String) throws -> [[String]] {
    let lines = try readRepositoryFile("tests/fixtures/\(name)").split(separator: "\n", omittingEmptySubsequences: false)
    return lines.dropFirst(2).filter { !$0.isEmpty }.map { $0.split(separator: "\t", omittingEmptySubsequences: false).map(String.init) }
}

private func same(_ got: Fraction, _ text: String) -> Bool {
    let p = text.split(separator: "/").map(String.init)
    return p.count == 2 && String(got.numerator) == p[0] && String(got.denominator) == p[1]
}

private func i128(_ s: String) throws -> Int128 {
    guard let v = Int128(s) else { throw ReplayFailure("not an Int128: \(s)") }
    return v
}

private func u128(_ s: String) throws -> UInt128 {
    guard let v = UInt128(s) else { throw ReplayFailure("not a UInt128: \(s)") }
    return v
}

private func u64(_ s: String) throws -> UInt64 {
    guard let v = UInt64(s) else { throw ReplayFailure("not a UInt64: \(s)") }
    return v
}

private func dbl(_ s: String) throws -> Double {
    guard let v = Double(s) else { throw ReplayFailure("not a Double: \(s)") }
    return v
}

/// Replays tests/fixtures/values.tsv. It gives the number of rows and the fixture names it used.
func replayValues() throws -> (count: Int, names: Set<String>) {
    var count = 0
    var names = Set<String>()
    for f in try fixtureRows("values.tsv") {
        let line = f.joined(separator: "\t")
        let function = f[0]
        let args = f[1].split(separator: ";", omittingEmptySubsequences: false).map(String.init)
        count += 1
        names.insert(function)
        if function.hasPrefix("parse_") {
            do {
                if function == "parse_roman" { _ = try Numconv.parseRoman(args[0]) } else { _ = try Numconv.parseCardinal(args[0]) }
                throw ReplayFailure("accepted: \(line)")
            } catch let e as NumconvError {
                try require("\(e.kind)".lowercased() == f[2].lowercased(), "kind of \(line): \(e.kind)")
                try require(!e.argument.isEmpty && !e.reason.isEmpty, "detail of \(line)")
            }
            continue
        }
        let got: String
        let back: Int128
        switch function {
        case "roman":
            let v = try i128(args[0])
            got = try Numconv.writeRoman(Int(v))
            back = Int128(try Numconv.parseRoman(f[3]))
            try require(back == v, "\(line) read back \(back)")
            try require(got == f[3], "\(line) gave \(got)")
            continue
        case "cardinal":
            let v = try i128(args[0])
            got = try Numconv.writeCardinal(v)
            back = try Numconv.parseCardinal(f[3])
            try require(back == v, "\(line) read back \(back)")
        case "ordinal":
            got = try Numconv.writeOrdinal(try u128(args[0]))
            back = 0
        case "ordinal_number":
            got = try Numconv.writeOrdinalNumber(try u128(args[0]))
            back = 0
        case "radix":
            let v = try i128(args[0])
            let base = Int(args[1])!
            got = try Numconv.writeRadix(v, base: base)
            back = try Numconv.parseRadix(f[3], base: base)
            try require(back == v, "\(line) read back \(back)")
        case "negative_radix":
            let v = try i128(args[0])
            let base = Int(args[1])!
            got = try Numconv.writeNegativeRadix(v, base: base)
            back = try Numconv.parseNegativeRadix(f[3], base: base)
            try require(back == v, "\(line) read back \(back)")
        case "balanced_ternary":
            let v = try i128(args[0])
            got = try Numconv.writeBalancedTernary(v)
            back = try Numconv.parseBalancedTernary(f[3])
            try require(back == v, "\(line) read back \(back)")
        default:
            throw ReplayFailure("unknown function \(function)")
        }
        try require(got == f[3], "\(line) gave \(got)")
    }
    try require(count > 4000, "too few fixtures: \(count)")
    return (count, names)
}

/// Replays tests/fixtures/fraction.tsv with the tolerances of the Java test.
func replayFractions() throws -> (count: Int, names: Set<String>) {
    var count = 0
    var names = Set<String>()
    for f in try fixtureRows("fraction.tsv") {
        let line = f.joined(separator: "\t")
        let a = f[1].split(separator: ";", omittingEmptySubsequences: false).map(String.init)
        let value = f[3]
        count += 1
        names.insert(f[0])
        switch f[0] {
        case "decimal_text_to_fraction":
            try require(same(try Numconv.decimalTextToFraction(f[1]), value), line)
        case "float_to_fraction_exact":
            try require(same(try Numconv.floatToFractionExact(try dbl(f[1])), value), line)
        case "best_fraction":
            let x = try dbl(a[0])
            let got = try Numconv.bestFraction(x, maxDenominator: try u64(a[1]))
            try require(value.split(separator: "|").contains { same(got, String($0)) }, line)
            let exact = try Numconv.floatToFractionExact(x)
            let again = try Numconv.bestFractionExact(
                numerator: exact.numerator, denominator: exact.denominator, maxDenominator: try u64(a[1]))
            try require(again == got, "exact \(line)")
        case "best_fraction_text":
            try require(same(try Numconv.bestFractionText(a[0], maxDenominator: try u64(a[1])), value), line)
        case "nearest_fraction_of":
            let p = try Numconv.nearestFractionOf(try dbl(a[0]), denominator: try u64(a[1]))
            try require("\(p.whole),\(p.numerator),\(p.denominator)" == value, line)
        case "nearest_fraction_error":
            let x = try dbl(a[0])
            let got = try Numconv.nearestFractionError(x, denominator: try u64(a[1]))
            try require(abs(got - (try dbl(value))) <= 1e-15 * abs(x) + 1e-300, line)
        case "write_feet_inches":
            try require(try Numconv.writeFeetInches(try dbl(a[0]), denominator: try u64(a[1])) == value, line)
        case "write_mixed":
            let n = try i128(a[0])
            let d = try u128(a[1])
            try require(try Numconv.writeMixed(numerator: n, denominator: d) == value, line)
            let back = try Numconv.parseFraction(try Numconv.writeFraction(numerator: n, denominator: d))
            try require(back.numerator * Int128(d) == n * Int128(back.denominator), "round trip \(line)")
        case "parse_fraction":
            if f[2].isEmpty {
                try require(same(try Numconv.parseFraction(f[1]), value), line)
            } else {
                do {
                    _ = try Numconv.parseFraction(f[1])
                    throw ReplayFailure("accepted: \(line)")
                } catch let e as NumconvError {
                    try require(e.kind == .invalid, line)
                }
            }
        case "is_terminating_decimal":
            try require(try Numconv.isTerminatingDecimal(try u128(f[1])) == (value == "true"), line)
        case "decimal_digits_needed":
            try require(try Numconv.decimalDigitsNeeded(try u128(f[1])) == Int(value), line)
        case "fraction_to_decimal_text":
            let mode: Rounding = a[3] == "half-even" ? .halfEven : (a[3] == "half-up" ? .halfUp : .towardZero)
            let got = try Numconv.fractionToDecimalText(
                numerator: try i128(a[0]), denominator: try u128(a[1]), digits: Int(a[2])!, rounding: mode)
            try require(got.text == value && got.exact == (f[4] == "exact"), line)
        default:
            throw ReplayFailure("unknown fraction function \(f[0])")
        }
    }
    try require(count > 1000, "too few fraction fixtures: \(count)")
    return (count, names)
}
