import com.ricemath.numconv.ErrorKind
import com.ricemath.numconv.NumconvException
import com.ricemath.numconv.kotlin.Fraction
import com.ricemath.numconv.kotlin.Numconv
import com.ricemath.numconv.kotlin.Rounding
import java.math.BigInteger
import java.nio.file.Files
import java.nio.file.Path
import kotlin.system.exitProcess

private fun check(condition: Boolean, message: String) {
    if (!condition) throw AssertionError(message)
}

private fun camel(name: String): String =
    name.split('_').mapIndexed { i, part -> if (i == 0) part else part.replaceFirstChar { it.uppercase() } }.joinToString("")

private fun rejected(call: () -> Unit): NumconvException {
    try {
        call()
    } catch (e: NumconvException) {
        return e
    }
    throw AssertionError("no exception")
}

/** Given each header function, when coverage runs, then it has a call or a line with a reason. */
private fun coverage(root: Path) {
    val header = Files.readString(root.resolve("capi/include/ricemath_numconv.h"))
    val names = Regex("rm_numconv_(\\w+)\\(").findAll(header).map { it.groupValues[1] }.toSortedSet()
    check(names.isNotEmpty(), "no function found in the C headers")
    val source = Files.readString(root.resolve("kotlin/src/main/kotlin/com/ricemath/numconv/kotlin/Numconv.kt"))
    val readme = Files.readString(root.resolve("kotlin/README.md"))
    val reasons = Files.readAllLines(root.resolve("kotlin/not-in-this-package.tsv"))
        .filter { it.isNotBlank() }
        .associate { line ->
            val parts = line.split('\t')
            check(parts.size == 2 && parts[1].isNotBlank(), "bad line in not-in-this-package.tsv: $line")
            parts[0] to parts[1]
        }
    val missing = mutableListOf<String>()
    for (name in names) {
        val method = camel(name)
        val called = source.contains("JavaNumconv.$method(")
        if (!called && name !in reasons) missing += name
        if (called && !readme.contains("`$method(")) missing += "$name (not on the page)"
        if (!called && name in reasons && !readme.contains(name)) missing += "$name (reason not on the page)"
    }
    check(missing.isEmpty(), "no wrapper call and no reason for: $missing")
    println("coverage ok: ${names.size} header functions, ${reasons.size} not in this package")
}

private fun u64(text: String): Long = java.lang.Long.parseUnsignedLong(text)

private fun same(got: Fraction, text: String): Boolean {
    val p = text.split("/")
    return got.numerator == BigInteger(p[0]) && got.denominator == BigInteger(p[1])
}

private fun replayIntegers(root: Path): Int {
    val lines = Files.readAllLines(root.resolve("tests/fixtures/values.tsv"))
    var count = 0
    for (line in lines.drop(2)) {
        val f = line.split("\t")
        val args = f[1].split(";")
        count++
        if (f[0].startsWith("parse_")) {
            val e = rejected { if (f[0] == "parse_roman") Numconv.parseRoman(args[0]) else Numconv.parseCardinal(args[0]) }
            check(e.kind().name.equals(f[2], ignoreCase = true), "kind of $line: ${e.kind()}")
            check(e.argument().isNotEmpty() && e.reason().isNotEmpty(), "detail of $line")
            continue
        }
        val v = BigInteger(args[0])
        val got: String
        val back: BigInteger
        when (f[0]) {
            "roman" -> { got = Numconv.writeRoman(v.intValueExact()); back = BigInteger.valueOf(Numconv.parseRoman(f[3]).toLong()) }
            "cardinal" -> { got = Numconv.writeCardinal(v); back = Numconv.parseCardinal(f[3]) }
            "ordinal" -> { got = Numconv.writeOrdinal(v); back = v }
            "ordinal_number" -> { got = Numconv.writeOrdinalNumber(v); back = v }
            "radix" -> {
                got = Numconv.writeRadix(v, base = args[1].toInt())
                back = Numconv.parseRadix(f[3], base = args[1].toInt())
            }
            "negative_radix" -> {
                got = Numconv.writeNegativeRadix(v, args[1].toInt())
                back = Numconv.parseNegativeRadix(f[3], args[1].toInt())
            }
            "balanced_ternary" -> { got = Numconv.writeBalancedTernary(v); back = Numconv.parseBalancedTernary(f[3]) }
            else -> throw AssertionError("unknown function ${f[0]}")
        }
        check(got == f[3], "$line gave $got")
        check(back == v, "$line read back $back")
    }
    check(count > 4000, "too few fixtures: $count")
    return count
}

private fun denominatorCall(name: String, a: List<String>) {
    val x = if (a.isNotEmpty() && !name.endsWith("_text")) a[0].toDouble() else 0.0
    when (name) {
        "best_fraction" -> Numconv.bestFraction(x, u64(a[1]))
        "best_fraction_text" -> Numconv.bestFractionText(a[0], u64(a[1]))
        "nearest_fraction_of" -> Numconv.nearestFractionOf(x, u64(a[1]))
        "nearest_fraction_error" -> Numconv.nearestFractionError(x, u64(a[1]))
        else -> Numconv.writeFeetInches(x, u64(a[1]))
    }
}

private val denominatorFunctions = setOf(
    "best_fraction", "best_fraction_text", "nearest_fraction_of", "nearest_fraction_error", "write_feet_inches",
)

private fun replayFractions(root: Path): Int {
    val lines = Files.readAllLines(root.resolve("tests/fixtures/fraction.tsv"))
    var count = 0
    for (line in lines.drop(2)) {
        val f = line.split("\t")
        val a = f[1].split(";")
        val value = f[3]
        count++
        if (f[0] in denominatorFunctions && u64(a[1]) < 0) {
            // A denominator above Long.MAX_VALUE does not fit a Long: the documented result is OVERFLOW.
            check(rejected { denominatorCall(f[0], a) }.kind() == ErrorKind.OVERFLOW, line)
            continue
        }
        when (f[0]) {
            "decimal_text_to_fraction" -> check(same(Numconv.decimalTextToFraction(f[1]), value), line)
            "float_to_fraction_exact" -> check(same(Numconv.floatToFractionExact(f[1].toDouble()), value), line)
            "best_fraction" -> {
                val x = a[0].toDouble()
                val got = Numconv.bestFraction(x, u64(a[1]))
                check(value.split("|").any { same(got, it) }, line)
                val exact = Numconv.floatToFractionExact(x)
                check(Numconv.bestFractionExact(exact.numerator, exact.denominator, u64(a[1])) == got, "exact $line")
            }
            "best_fraction_text" -> check(same(Numconv.bestFractionText(a[0], u64(a[1])), value), line)
            "nearest_fraction_of" -> {
                val p = Numconv.nearestFractionOf(a[0].toDouble(), u64(a[1]))
                check("${p.whole},${p.numerator},${p.denominator}" == value, line)
            }
            "nearest_fraction_error" -> {
                val x = a[0].toDouble()
                val got = Numconv.nearestFractionError(x, u64(a[1]))
                check(Math.abs(got - value.toDouble()) <= 1e-15 * Math.abs(x) + 1e-300, line)
            }
            "write_feet_inches" -> check(Numconv.writeFeetInches(a[0].toDouble(), u64(a[1])) == value, line)
            "write_mixed" -> {
                val n = BigInteger(a[0])
                val d = BigInteger(a[1])
                check(Numconv.writeMixed(n, d) == value, line)
                val back = Numconv.parseFraction(Numconv.writeFraction(n, d))
                check(back.numerator.multiply(d) == n.multiply(back.denominator), "round trip $line")
            }
            "parse_fraction" ->
                if (f[2].isEmpty()) {
                    check(same(Numconv.parseFraction(f[1]), value), line)
                } else {
                    check(rejected { Numconv.parseFraction(f[1]) }.kind() == ErrorKind.INVALID, line)
                }
            "is_terminating_decimal" -> check(Numconv.isTerminatingDecimal(BigInteger(f[1])) == (value == "true"), line)
            "decimal_digits_needed" -> check(Numconv.decimalDigitsNeeded(BigInteger(f[1])) == value.toLong(), line)
            "fraction_to_decimal_text" -> {
                val mode = when (a[3]) {
                    "half-even" -> Rounding.HALF_EVEN
                    "half-up" -> Rounding.HALF_UP
                    else -> Rounding.TOWARD_ZERO
                }
                val got = Numconv.fractionToDecimalText(BigInteger(a[0]), BigInteger(a[1]), a[2].toInt(), rounding = mode)
                check(got.text == value && got.exact == (f[4] == "exact"), line)
            }
            else -> throw AssertionError("unknown fraction function ${f[0]}")
        }
    }
    check(count > 1000, "too few fraction fixtures: $count")
    return count
}

/** Given the replay data of the Java tests, when the replay runs, then each result agrees. */
private fun replay(root: Path) {
    println("replay ok: ${replayIntegers(root)} integer rows, ${replayFractions(root)} fraction rows")
    println("replay note: no float form: the Java package and the C library have no f32 call, so only double is replayed")
    println("replay note: no replay data for uncertain results: the library has no such call")
}

/** Given input that the C library rejects, when called, then the exception names kind and fields. */
private fun errors() {
    var e = rejected { Numconv.parseRadix("2", base = 2) }
    check(e.kind() == ErrorKind.INVALID && e.argument().isNotEmpty() && e.reason().isNotEmpty(), "invalid: $e")
    e = rejected { Numconv.writeRadix(5L, base = 1) }
    check(e.kind() == ErrorKind.INVALID, "base 1: $e")
    e = rejected { Numconv.writeRoman(0) }
    check(e.kind() == ErrorKind.INVALID, "roman 0: $e")
    e = rejected { Numconv.writeOrdinal(-1L) }
    check(e.kind() == ErrorKind.OVERFLOW && e.argument() == "value", "negative ordinal: $e")
    e = rejected { Numconv.writeCardinal(BigInteger.ONE.shiftLeft(127)) }
    check(e.kind() == ErrorKind.OVERFLOW, "too large: $e")
    e = rejected { Numconv.parseFraction("1/0") }
    check(e.kind() == ErrorKind.INVALID, "1/0: $e")
    e = rejected { Numconv.bestFraction(1.5, 0) }
    check(e.kind() == ErrorKind.INVALID || e.kind() == ErrorKind.OVERFLOW, "zero limit: $e")
    check(Numconv.writeCardinal(42L) == "forty-two", "process still works")
    check(Numconv.writeRadix(255L) == "255", "default base 10")
    println("errors ok")
}

/** Given the page, when it is read, then it has no preparation mark and lists each function. */
private fun page(root: Path) {
    val readme = Files.readString(root.resolve("kotlin/README.md"))
    check(!readme.contains("<!-- package: in preparation -->"), "page still says in preparation")
    for (heading in listOf("## Install", "## Example", "## Errors", "## Functions", "## Release notes")) {
        check(readme.contains("\n$heading"), "page has no $heading")
    }
    for (word in listOf("Maven Central", "Packagist", "NuGet")) {
        check(!readme.contains("is on $word"), "page says the package is on $word")
    }
    println("page ok")
}

fun main(args: Array<String>) {
    val root = Path.of(if (args.size > 1) args[1] else ".")
    try {
        when (val name = args.firstOrNull()) {
            "coverage" -> coverage(root)
            "replay" -> replay(root)
            "errors" -> errors()
            "page" -> page(root)
            else -> throw AssertionError("unknown test: $name (use coverage, replay, errors or page)")
        }
    } catch (e: AssertionError) {
        System.err.println("FAILED: ${e.message}")
        exitProcess(1)
    }
}
