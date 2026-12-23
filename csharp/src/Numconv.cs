using System;
using System.Text;

namespace RiceMath.Numconv;

/// <summary>Turn whole numbers into text and text back into whole numbers.</summary>
public static unsafe class Numconv
{
    private const int StartSize = 256;

    private delegate int Writer(byte* output, nuint size, nuint* needed, RmDetail* detail);

    private static RmI128 ToC(Int128 v) => new((long)(v >> 64), (ulong)(v & ulong.MaxValue));

    private static RmU128 ToC(UInt128 v) => new((ulong)(v >> 64), (ulong)(v & ulong.MaxValue));

    private static Int128 FromC(RmI128 v) => (Int128)(((UInt128)(ulong)v.High << 64) | v.Low);

    private static NumconvException Fail(int status, RmDetail d)
    {
        NumconvErrorKind kind = status is >= 1 and <= 5 ? (NumconvErrorKind)status : NumconvErrorKind.Internal;
        string argument = d.Argument == null ? string.Empty : Encoding.UTF8.GetString(d.Argument, checked((int)d.ArgumentLen));
        string reason = d.Reason == null ? string.Empty : Encoding.UTF8.GetString(d.Reason, checked((int)d.ReasonLen));
        return new NumconvException(kind, argument, reason, (long)d.Expected, (long)d.Found);
    }

    private static string Write(Writer call)
    {
        Native.EnsureResolver();
        int size = StartSize;
        for (int attempt = 0; attempt < 3; attempt++)
        {
            byte[] buffer = new byte[size];
            RmDetail detail = default;
            nuint needed = 0;
            int status;
            fixed (byte* p = buffer)
            {
                status = call(p, (nuint)size, &needed, &detail);
            }
            if (status == 0)
            {
                return Encoding.ASCII.GetString(buffer, 0, checked((int)needed));
            }
            if (status == 2 && needed > (nuint)size)
            {
                size = checked((int)needed);
                continue;
            }
            throw Fail(status, detail);
        }
        throw new NumconvException(NumconvErrorKind.Internal, "size", "buffer size did not settle", 0, 0);
    }

    private static T Parse<T>(string text, Func<byte[], T> call)
    {
        Native.EnsureResolver();
        ArgumentNullException.ThrowIfNull(text);
        return call(Encoding.UTF8.GetBytes(text));
    }

    /// <summary>Writes a standard Roman numeral for 1 to 3999.</summary>
    public static string WriteRoman(int value)
    {
        if (value is < 0 or > ushort.MaxValue)
        {
            throw new NumconvException(NumconvErrorKind.Overflow, "value", "value must fit 16 bits", ushort.MaxValue, value);
        }
        ushort v = (ushort)value;
        return Write((o, s, n, d) => Native.WriteRoman(v, o, s, n, d));
    }

    /// <summary>Writes the English name of a signed 128-bit integer.</summary>
    public static string WriteCardinal(Int128 value)
    {
        RmI128 v = ToC(value);
        return Write((o, s, n, d) => Native.WriteCardinal(v, o, s, n, d));
    }

    /// <summary>Writes the English ordinal name of an unsigned 128-bit integer.</summary>
    public static string WriteOrdinal(UInt128 value)
    {
        RmU128 v = ToC(value);
        return Write((o, s, n, d) => Native.WriteOrdinal(v, o, s, n, d));
    }

    /// <summary>Writes ordinal digits, such as 21st.</summary>
    public static string WriteOrdinalNumber(UInt128 value)
    {
        RmU128 v = ToC(value);
        return Write((o, s, n, d) => Native.WriteOrdinalNumber(v, o, s, n, d));
    }

    /// <summary>Writes a signed 128-bit integer in base 2 to 36.</summary>
    public static string WriteRadix(Int128 value, int radix)
    {
        RmI128 v = ToC(value);
        return Write((o, s, n, d) => Native.WriteRadix(v, (uint)radix, o, s, n, d));
    }

    /// <summary>Writes digits in base minus radix.</summary>
    public static string WriteNegativeRadix(Int128 value, int radix)
    {
        RmI128 v = ToC(value);
        return Write((o, s, n, d) => Native.WriteNegativeRadix(v, (uint)radix, o, s, n, d));
    }

    /// <summary>Writes balanced ternary with the digits -, 0 and +.</summary>
    public static string WriteBalancedTernary(Int128 value)
    {
        RmI128 v = ToC(value);
        return Write((o, s, n, d) => Native.WriteBalancedTernary(v, o, s, n, d));
    }

    /// <summary>Reads a strict standard Roman numeral.</summary>
    public static int ParseRoman(string text) => Parse(text, bytes =>
    {
        RmDetail detail = default;
        ushort result = 0;
        int status;
        fixed (byte* p = bytes)
        {
            status = Native.ParseRoman(p, (nuint)bytes.Length, &result, &detail);
        }
        return status == 0 ? (int)result : throw Fail(status, detail);
    });

    /// <summary>Reads the exact English form that the writer makes.</summary>
    public static Int128 ParseCardinal(string text) =>
        Parse(text, bytes => ParseWide(bytes, (p, l, o, d) => Native.ParseCardinal(p, l, o, d)));

    /// <summary>Reads digits in base 2 to 36.</summary>
    public static Int128 ParseRadix(string text, int radix) =>
        Parse(text, bytes => ParseWide(bytes, (p, l, o, d) => Native.ParseRadix(p, l, (uint)radix, o, d)));

    /// <summary>Reads digits in base minus radix.</summary>
    public static Int128 ParseNegativeRadix(string text, int radix) =>
        Parse(text, bytes => ParseWide(bytes, (p, l, o, d) => Native.ParseNegativeRadix(p, l, (uint)radix, o, d)));

    /// <summary>Reads balanced ternary.</summary>
    public static Int128 ParseBalancedTernary(string text) =>
        Parse(text, bytes => ParseWide(bytes, (p, l, o, d) => Native.ParseBalancedTernary(p, l, o, d)));

    private delegate int WideParser(byte* input, nuint length, RmI128* output, RmDetail* detail);

    private static Int128 ParseWide(byte[] bytes, WideParser call)
    {
        RmDetail detail = default;
        RmI128 result = default;
        int status;
        fixed (byte* p = bytes)
        {
            status = call(p, (nuint)bytes.Length, &result, &detail);
        }
        return status == 0 ? FromC(result) : throw Fail(status, detail);
    }
}
