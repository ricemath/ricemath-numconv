using System;
using System.Text;

namespace RiceMath.Numconv;

/// <summary>A fraction in lowest terms. The numerator fits 127 bits and the denominator fits 128 bits.</summary>
/// <param name="Numerator">The signed numerator.</param>
/// <param name="Denominator">The denominator, at least 1.</param>
public readonly record struct Fraction(Int128 Numerator, UInt128 Denominator);

/// <summary>How a decimal text rounds the last digit.</summary>
public enum Rounding
{
    /// <summary>Ties go to the even digit.</summary>
    HalfEven = 0,

    /// <summary>Ties go away from zero.</summary>
    HalfUp = 1,

    /// <summary>The extra digits are cut off.</summary>
    TowardZero = 2,
}

public static unsafe partial class Numconv
{
    private delegate int FractionParser(RmI128* num, RmU128* den, RmDetail* detail);

    private static Fraction Pair(FractionParser call)
    {
        Native.EnsureResolver();
        RmDetail detail = default;
        RmI128 num = default;
        RmU128 den = default;
        int status = call(&num, &den, &detail);
        return status == 0 ? new Fraction(FromC(num), FromC(den)) : throw Fail(status, detail);
    }

    private static UInt128 FromC(RmU128 v) => ((UInt128)v.High << 64) | v.Low;

    private static Fraction PairText(string text, Func<byte[], Fraction> call)
    {
        ArgumentNullException.ThrowIfNull(text);
        return call(Encoding.UTF8.GetBytes(text));
    }

    /// <summary>Reads a decimal text such as 1.50 as an exact fraction.</summary>
    public static Fraction DecimalTextToFraction(string text) => PairText(text, bytes =>
    {
        fixed (byte* p = bytes.Length == 0 ? new byte[1] : bytes)
        {
            byte* q = p;
            nuint n = (nuint)bytes.Length;
            return Pair((num, den, d) => Native.DecimalTextToFraction(q, n, num, den, d));
        }
    });

    /// <summary>Gives the exact value of a double as a fraction.</summary>
    public static Fraction FloatToFractionExact(double x) =>
        Pair((num, den, d) => Native.FloatToFractionExact(x, num, den, d));

    /// <summary>Gives the fraction nearest to a double with a denominator of at most maxDenominator.</summary>
    public static Fraction BestFraction(double x, ulong maxDenominator) =>
        Pair((num, den, d) => Native.BestFraction(x, maxDenominator, num, den, d));

    /// <summary>Gives the fraction nearest to num/den with a denominator of at most maxDenominator.</summary>
    public static Fraction BestFractionExact(Int128 numerator, UInt128 denominator, ulong maxDenominator)
    {
        RmI128 n = ToC(numerator);
        RmU128 dd = ToC(denominator);
        return Pair((num, den, d) => Native.BestFractionExact(n, dd, maxDenominator, num, den, d));
    }

    /// <summary>Gives the best fraction of a decimal text with a denominator of at most maxDenominator.</summary>
    public static Fraction BestFractionText(string text, ulong maxDenominator) => PairText(text, bytes =>
    {
        fixed (byte* p = bytes.Length == 0 ? new byte[1] : bytes)
        {
            byte* q = p;
            nuint n = (nuint)bytes.Length;
            return Pair((num, den, d) => Native.BestFractionText(q, n, maxDenominator, num, den, d));
        }
    });

    /// <summary>Splits a double into whole, numerator and denominator at a fixed denominator. The result is not reduced.</summary>
    public static (Int128 Whole, Int128 Numerator, UInt128 Denominator) NearestFractionOf(double x, ulong denominator)
    {
        Native.EnsureResolver();
        RmDetail detail = default;
        RmI128 whole = default;
        RmI128 num = default;
        RmU128 den = default;
        int status = Native.NearestFractionOf(x, denominator, &whole, &num, &den, &detail);
        return status == 0 ? (FromC(whole), FromC(num), FromC(den)) : throw Fail(status, detail);
    }

    /// <summary>Gives the signed error of the nearest fraction with the given denominator.</summary>
    public static double NearestFractionError(double x, ulong denominator)
    {
        Native.EnsureResolver();
        RmDetail detail = default;
        double result = 0;
        int status = Native.NearestFractionError(x, denominator, &result, &detail);
        return status == 0 ? result : throw Fail(status, detail);
    }

    /// <summary>Writes a mixed number such as 133 15/26.</summary>
    public static string WriteMixed(Int128 numerator, UInt128 denominator)
    {
        RmI128 n = ToC(numerator);
        RmU128 dd = ToC(denominator);
        return Write((o, s, w, d) => Native.WriteMixed(n, dd, o, s, w, d));
    }

    /// <summary>Writes a fraction such as 37/16.</summary>
    public static string WriteFraction(Int128 numerator, UInt128 denominator)
    {
        RmI128 n = ToC(numerator);
        RmU128 dd = ToC(denominator);
        return Write((o, s, w, d) => Native.WriteFraction(n, dd, o, s, w, d));
    }

    /// <summary>Reads 37/16 or 2 5/16 as a fraction in lowest terms.</summary>
    public static Fraction ParseFraction(string text) => PairText(text, bytes =>
    {
        fixed (byte* p = bytes.Length == 0 ? new byte[1] : bytes)
        {
            byte* q = p;
            nuint n = (nuint)bytes.Length;
            return Pair((num, den, d) => Native.ParseFraction(q, n, num, den, d));
        }
    });

    /// <summary>Tells whether 1/denominator has a finite decimal form.</summary>
    public static bool IsTerminatingDecimal(UInt128 denominator)
    {
        Native.EnsureResolver();
        RmDetail detail = default;
        byte result = 0;
        int status = Native.IsTerminatingDecimal(ToC(denominator), &result, &detail);
        return status == 0 ? result != 0 : throw Fail(status, detail);
    }

    /// <summary>Gives the number of decimal digits that 1/denominator needs. The denominator must have a finite form.</summary>
    public static uint DecimalDigitsNeeded(UInt128 denominator)
    {
        Native.EnsureResolver();
        RmDetail detail = default;
        uint result = 0;
        int status = Native.DecimalDigitsNeeded(ToC(denominator), &result, &detail);
        return status == 0 ? result : throw Fail(status, detail);
    }

    /// <summary>Writes a fraction as decimal text with the given digits. Exact is true when no digit was lost.</summary>
    public static (string Text, bool Exact) FractionToDecimalText(Int128 numerator, UInt128 denominator, uint digits, Rounding rounding)
    {
        RmI128 n = ToC(numerator);
        RmU128 dd = ToC(denominator);
        byte[] flag = new byte[1];
        string text = Write((o, s, w, d) =>
        {
            fixed (byte* e = flag)
            {
                return Native.FractionToDecimalText(n, dd, digits, (uint)rounding, o, s, w, e, d);
            }
        });
        return (text, flag[0] != 0);
    }

    /// <summary>Writes a length in inches as feet, inches and a fraction, such as 5' 3 7/16".</summary>
    public static string WriteFeetInches(double totalInches, ulong denominator) =>
        Write((o, s, w, d) => Native.WriteFeetInches(totalInches, denominator, o, s, w, d));
}
