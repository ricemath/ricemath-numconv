package com.ricemath.numconv.kotlin

import java.math.BigInteger
import com.ricemath.numconv.Numconv as JavaNumconv

/** A fraction in lowest terms. The numerator fits 127 bits and the denominator fits 128 bits. */
public data class Fraction(
    /** The signed numerator. */
    val numerator: BigInteger,
    /** The denominator, 1 or more. */
    val denominator: BigInteger,
)

/** The parts of a fraction with a whole part. They are not reduced. */
public data class Parts(
    /** The whole part. */
    val whole: BigInteger,
    /** The numerator, with the sign of the value. */
    val numerator: BigInteger,
    /** The denominator. */
    val denominator: BigInteger,
)

/** A decimal text and a flag that tells if no digit was lost. */
public data class DecimalText(
    /** The decimal text. */
    val text: String,
    /** True when no digit was lost. */
    val exact: Boolean,
)

/** How a decimal text rounds the last digit. */
public enum class Rounding {
    /** Ties go to the even digit. */
    HALF_EVEN,

    /** Ties go away from zero. */
    HALF_UP,

    /** The extra digits are cut off. */
    TOWARD_ZERO,
}

private fun com.ricemath.numconv.Numconv.Fraction.toKotlin(): Fraction = Fraction(numerator(), denominator())

private fun Rounding.toJava(): JavaNumconv.Rounding = when (this) {
    Rounding.HALF_EVEN -> JavaNumconv.Rounding.HALF_EVEN
    Rounding.HALF_UP -> JavaNumconv.Rounding.HALF_UP
    Rounding.TOWARD_ZERO -> JavaNumconv.Rounding.TOWARD_ZERO
}

/**
 * Kotlin layer over the Java package. It makes no calculation and no native call.
 * A failure throws `com.ricemath.numconv.NumconvException`, which has `kind()`,
 * `argument()`, `reason()`, `expected()` and `found()`.
 * All integer values and bases have no units.
 */
public object Numconv {
    /** Writes [value] (1 to 3999) as a standard Roman numeral. */
    public fun writeRoman(value: Int): String = JavaNumconv.writeRoman(value)

    /** Reads a strict standard Roman numeral. */
    public fun parseRoman(text: String): Int = JavaNumconv.parseRoman(text)

    /** Writes a signed 128-bit [value] as an English name. */
    public fun writeCardinal(value: BigInteger): String = JavaNumconv.writeCardinal(value)

    /** Writes a [value] as an English name. */
    public fun writeCardinal(value: Long): String = JavaNumconv.writeCardinal(value)

    /** Reads the exact English form that [writeCardinal] writes. */
    public fun parseCardinal(text: String): BigInteger = JavaNumconv.parseCardinal(text)

    /** Writes an unsigned 128-bit [value] as an English ordinal name. */
    public fun writeOrdinal(value: BigInteger): String = JavaNumconv.writeOrdinal(value)

    /** Writes a [value] as an English ordinal name. */
    public fun writeOrdinal(value: Long): String = JavaNumconv.writeOrdinal(value)

    /** Writes an unsigned 128-bit [value] as ordinal digits, such as `21st`. */
    public fun writeOrdinalNumber(value: BigInteger): String = JavaNumconv.writeOrdinalNumber(value)

    /** Writes a [value] as ordinal digits, such as `21st`. */
    public fun writeOrdinalNumber(value: Long): String = JavaNumconv.writeOrdinalNumber(value)

    /** Writes a signed 128-bit [value] in [base] 2 to 36. */
    public fun writeRadix(value: BigInteger, base: Int = 10): String = JavaNumconv.writeRadix(value, base)

    /** Writes a [value] in [base] 2 to 36. */
    public fun writeRadix(value: Long, base: Int = 10): String = JavaNumconv.writeRadix(value, base)

    /** Reads digits in [base] 2 to 36. */
    public fun parseRadix(text: String, base: Int = 10): BigInteger = JavaNumconv.parseRadix(text, base)

    /** Writes a signed 128-bit [value] in base minus [base]. [base] is 2 to 36. */
    public fun writeNegativeRadix(value: BigInteger, base: Int): String = JavaNumconv.writeNegativeRadix(value, base)

    /** Writes a [value] in base minus [base]. */
    public fun writeNegativeRadix(value: Long, base: Int): String = JavaNumconv.writeNegativeRadix(value, base)

    /** Reads digits in base minus [base]. */
    public fun parseNegativeRadix(text: String, base: Int): BigInteger = JavaNumconv.parseNegativeRadix(text, base)

    /** Writes a signed 128-bit [value] in balanced ternary with the digits `-`, `0` and `+`. */
    public fun writeBalancedTernary(value: BigInteger): String = JavaNumconv.writeBalancedTernary(value)

    /** Writes a [value] in balanced ternary. */
    public fun writeBalancedTernary(value: Long): String = JavaNumconv.writeBalancedTernary(value)

    /** Reads balanced ternary. */
    public fun parseBalancedTernary(text: String): BigInteger = JavaNumconv.parseBalancedTernary(text)

    /** Gives the exact value of a decimal [text] such as `1.50`. */
    public fun decimalTextToFraction(text: String): Fraction = JavaNumconv.decimalTextToFraction(text).toKotlin()

    /** Gives the exact value of a double [x]. */
    public fun floatToFractionExact(x: Double): Fraction = JavaNumconv.floatToFractionExact(x).toKotlin()

    /** Gives the nearest fraction to [x] with a denominator of at most [maxDenominator]. */
    public fun bestFraction(x: Double, maxDenominator: Long): Fraction =
        JavaNumconv.bestFraction(x, maxDenominator).toKotlin()

    /** Gives the nearest fraction to an exact fraction, with a denominator of at most [maxDenominator]. */
    public fun bestFractionExact(numerator: BigInteger, denominator: BigInteger, maxDenominator: Long): Fraction =
        JavaNumconv.bestFractionExact(numerator, denominator, maxDenominator).toKotlin()

    /** Gives the nearest fraction to a decimal [text], with a denominator of at most [maxDenominator]. */
    public fun bestFractionText(text: String, maxDenominator: Long): Fraction =
        JavaNumconv.bestFractionText(text, maxDenominator).toKotlin()

    /** Gives the whole part and the fraction of [x] over [denominator]. It does not reduce. */
    public fun nearestFractionOf(x: Double, denominator: Long): Parts =
        JavaNumconv.nearestFractionOf(x, denominator).let { Parts(it.whole(), it.numerator(), it.denominator()) }

    /** Gives the signed error of the fraction that [nearestFractionOf] gives. */
    public fun nearestFractionError(x: Double, denominator: Long): Double =
        JavaNumconv.nearestFractionError(x, denominator)

    /** Writes a mixed number such as `133 15/26`. */
    public fun writeMixed(numerator: BigInteger, denominator: BigInteger): String =
        JavaNumconv.writeMixed(numerator, denominator)

    /** Writes a fraction such as `37/16`. */
    public fun writeFraction(numerator: BigInteger, denominator: BigInteger): String =
        JavaNumconv.writeFraction(numerator, denominator)

    /** Reads `37/16` or `2 5/16`. */
    public fun parseFraction(text: String): Fraction = JavaNumconv.parseFraction(text).toKotlin()

    /** Tells if the decimal form of 1 over [denominator] is finite. */
    public fun isTerminatingDecimal(denominator: BigInteger): Boolean = JavaNumconv.isTerminatingDecimal(denominator)

    /** Gives the number of digits of a finite decimal form. */
    public fun decimalDigitsNeeded(denominator: BigInteger): Long = JavaNumconv.decimalDigitsNeeded(denominator)

    /** Writes a fraction as decimal text with [digits] digits after the point. */
    public fun fractionToDecimalText(
        numerator: BigInteger,
        denominator: BigInteger,
        digits: Int,
        rounding: Rounding = Rounding.HALF_EVEN,
    ): DecimalText =
        JavaNumconv.fractionToDecimalText(numerator, denominator, digits, rounding.toJava())
            .let { DecimalText(it.text(), it.exact()) }

    /** Writes [totalInches] as feet and inches with a fraction of [denominator], such as `5' 3 7/16"`. */
    public fun writeFeetInches(totalInches: Double, denominator: Long): String =
        JavaNumconv.writeFeetInches(totalInches, denominator)
}
