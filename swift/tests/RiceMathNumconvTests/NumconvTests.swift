import Foundation
import XCTest
import RiceMathNumconv

/// Reads the header and the wrapper. It gives the function names of the C headers.
private func headerFunctions() throws -> [String] {
    let header = try readRepositoryFile("capi/include/ricemath_numconv.h")
    let regex = try NSRegularExpression(pattern: "rm_numconv_(\\w+)\\(")
    let range = NSRange(header.startIndex..., in: header)
    return regex.matches(in: header, range: range).compactMap { m in
        Range(m.range(at: 1), in: header).map { String(header[$0]) }
    }
}

private func camel(_ name: String) -> String {
    var out = ""
    var up = false
    for c in name {
        if c == "_" { up = true } else { out += up ? String(c).uppercased() : String(c); up = false }
    }
    return out
}

final class NumconvTests: XCTestCase {
    /// Given each header function, when coverage runs, then it has a call, or a line with a reason.
    func testCoverage() throws {
        let names = try headerFunctions()
        XCTAssertFalse(names.isEmpty, "the headers have no function")
        let wrapper = try readRepositoryFile("swift/Sources/RiceMathNumconv/Numconv.swift")
        let page = try readRepositoryFile("swift/README.md")
        var excluded = Set<String>()
        for line in try readRepositoryFile("swift/not-in-this-package.tsv").split(separator: "\n") {
            let parts = line.split(separator: "\t", omittingEmptySubsequences: false)
            XCTAssertEqual(parts.count, 2, "bad line in not-in-this-package.tsv: \(line)")
            if parts.count == 2 {
                XCTAssertFalse(parts[1].isEmpty, "no reason for \(parts[0])")
                excluded.insert(String(parts[0]))
            }
        }
        for name in names where !excluded.contains(name) {
            let swiftName = camel(name)
            XCTAssertTrue(wrapper.contains("rm_numconv_\(name)("), "no call of \(name) in the wrapper")
            XCTAssertTrue(wrapper.contains("static func \(swiftName)("), "no Swift function for \(name)")
            XCTAssertTrue(page.contains("`\(swiftName)("), "the page does not list \(swiftName)")
        }
    }

    /// Given the fixtures, when the replay runs, then each result agrees at the tolerance of the Java test.
    func testReplay() throws {
        let values = try replayValues()
        let fractions = try replayFractions()
        print("replay: \(values.count) value rows, \(fractions.count) fraction rows")
        let replayed = values.names.union(fractions.names)
        let alias: [String: [String]] = [
            "roman": ["write_roman", "parse_roman"], "cardinal": ["write_cardinal", "parse_cardinal"],
            "ordinal": ["write_ordinal"], "ordinal_number": ["write_ordinal_number"],
            "radix": ["write_radix", "parse_radix"], "negative_radix": ["write_negative_radix", "parse_negative_radix"],
            "balanced_ternary": ["write_balanced_ternary", "parse_balanced_ternary"],
            "write_mixed": ["write_mixed", "write_fraction"], "best_fraction": ["best_fraction", "best_fraction_exact"],
        ]
        var covered = Set<String>()
        for name in replayed { covered.formUnion(alias[name] ?? [name]) }
        for name in try headerFunctions() where !covered.contains(name) {
            print("no replay data for \(name): the fixtures have no row for it")
        }
        print("float: the fixtures have no row in float, so the float forms are compared with the double forms")
    }

    /// Given a value that a float holds exactly, when the float form runs, then it equals the double form.
    func testFloatForms() throws {
        for x: Float in [0.5, 2.3, -63.44, 3.1415927, 0.1] {
            let d = Double(x)
            XCTAssertEqual(try Numconv.floatToFractionExact(x), try Numconv.floatToFractionExact(d))
            XCTAssertEqual(try Numconv.bestFraction(x, maxDenominator: 100), try Numconv.bestFraction(d, maxDenominator: 100))
            XCTAssertEqual(try Numconv.nearestFractionOf(x, denominator: 16), try Numconv.nearestFractionOf(d, denominator: 16))
            XCTAssertEqual(try Numconv.nearestFractionError(x, denominator: 16), try Numconv.nearestFractionError(d, denominator: 16))
            XCTAssertEqual(try Numconv.writeFeetInches(x, denominator: 16), try Numconv.writeFeetInches(d, denominator: 16))
        }
    }

    private func rejected(_ call: () throws -> Any) throws -> NumconvError {
        do { _ = try call() } catch let e as NumconvError { return e }
        throw ReplayFailure("no error")
    }

    /// Given input that the C library rejects, when called, then the error names kind and fields.
    func testErrors() throws {
        var e = try rejected { try Numconv.parseRadix("2", base: 2) }
        XCTAssertEqual(e.kind, .invalid)
        XCTAssertFalse(e.argument.isEmpty)
        XCTAssertFalse(e.reason.isEmpty)
        e = try rejected { try Numconv.writeRadix(5, base: 1) }
        XCTAssertEqual(e.kind, .invalid)
        e = try rejected { try Numconv.writeRoman(0) }
        XCTAssertEqual(e.kind, .invalid)
        e = try rejected { try Numconv.writeRoman(70000) }
        XCTAssertEqual(e.kind, .overflow)
        e = try rejected { try Numconv.parseRadix("1" + String(repeating: "0", count: 200), base: 10) }
        XCTAssertEqual(e.kind, .overflow)
        e = try rejected { try Numconv.parseFraction("1/0") }
        XCTAssertEqual(e.kind, .invalid)
        XCTAssertFalse(e.argument.isEmpty)
        _ = try rejected { try Numconv.bestFraction(Double.nan, maxDenominator: 10) }
        _ = try rejected { try Numconv.bestFraction(1.5, maxDenominator: 0) }
        _ = try rejected { try Numconv.decimalDigitsNeeded(3) }
        e = try rejected { try Numconv.writeMixed(numerator: Int128.max, denominator: 1) }
        XCTAssertNotEqual(e.kind, .invalid)
        e = try rejected { try Numconv.parseRoman("") }
        XCTAssertEqual(e.kind, .invalid)
        XCTAssertEqual(try Numconv.writeCardinal(42), "forty-two")
    }

    /// Given four threads, when each replays the fixtures, then the results agree.
    func testFourThreads() async throws {
        let counts = try await withThrowingTaskGroup(of: Int.self) { group in
            for _ in 0..<4 {
                group.addTask {
                    let v = try replayValues()
                    let f = try replayFractions()
                    return v.count + f.count
                }
            }
            var all: [Int] = []
            for try await c in group { all.append(c) }
            return all
        }
        XCTAssertEqual(counts.count, 4)
        XCTAssertEqual(Set(counts).count, 1, "thread results differ: \(counts)")
    }
}
