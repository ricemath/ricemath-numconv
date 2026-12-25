using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text.RegularExpressions;
using System.Threading;
using RiceMath.Numconv;

internal static class Program
{
    // Header functions with no C# method, each with its reason in csharp/README.md.
    private static readonly HashSet<string> Exceptions = new()
    {
        "decimal_text_to_fraction", "float_to_fraction_exact", "best_fraction", "best_fraction_exact",
        "best_fraction_text", "nearest_fraction_of", "nearest_fraction_error", "write_mixed", "write_fraction",
        "parse_fraction", "is_terminating_decimal", "decimal_digits_needed", "fraction_to_decimal_text",
        "write_feet_inches",
    };

    private static int failures;

    private static void Check(bool ok, string message)
    {
        if (!ok)
        {
            Interlocked.Increment(ref failures);
            Console.Error.WriteLine("FAIL: " + message);
        }
    }

    private static string CamelName(string snake) =>
        string.Concat(snake.Split('_').Select(p => char.ToUpperInvariant(p[0]) + p[1..]));

    private static int Main(string[] args)
    {
        string root = args.Length > 0 ? args[0] : Directory.GetCurrentDirectory();
        Coverage(root);
        int count = Replay(root);
        Errors();
        Threads(root);
        Loader();
        Console.WriteLine("replayed " + count + " fixtures; failures: " + failures);
        return failures == 0 ? 0 : 1;
    }

    /// <summary>Given each header function, when coverage runs, then it has a method or a reason in the README.</summary>
    private static void Coverage(string root)
    {
        string header = File.ReadAllText(Path.Combine(root, "capi/include/ricemath_numconv.h"));
        string readme = File.ReadAllText(Path.Combine(root, "csharp/README.md"));
        int count = 0;
        foreach (Match m in Regex.Matches(header, @"int32_t rm_numconv_(\w+)\("))
        {
            count++;
            string name = CamelName(m.Groups[1].Value);
            MethodInfo? method = typeof(Numconv).GetMethod(name, BindingFlags.Public | BindingFlags.Static);
            Check(method != null || Exceptions.Contains(m.Groups[1].Value), "no C# method for " + m.Groups[1].Value);
            Check(readme.Contains("`" + name + "(", StringComparison.Ordinal), "README does not list " + name);
        }
        Check(count == 26, "expected 26 header functions, found " + count);
    }

    private static int Replay(string root)
    {
        string[] lines = File.ReadAllLines(Path.Combine(root, "tests/fixtures/values.tsv"));
        int count = 0;
        foreach (string line in lines.Skip(2))
        {
            ReplayLine(line);
            count++;
        }
        Check(count > 4000, "too few fixtures: " + count);
        return count;
    }

    private static void ReplayLine(string line)
    {
        string[] f = line.Split('\t');
        string function = f[0];
        string[] a = f[1].Split(';');
        if (function.StartsWith("parse_", StringComparison.Ordinal))
        {
            try
            {
                if (function == "parse_roman") { Numconv.ParseRoman(a[0]); } else { Numconv.ParseCardinal(a[0]); }
                Check(false, "accepted: " + line);
            }
            catch (NumconvException e)
            {
                Check(string.Equals(e.Kind.ToString(), f[2], StringComparison.OrdinalIgnoreCase), "kind of " + line + ": " + e.Kind);
                Check(e.Argument.Length > 0 && e.Reason.Length > 0, "detail of " + line);
            }
            return;
        }
        Int128 v = Int128.Parse(a[0], CultureInfo.InvariantCulture);
        int radix = a.Length > 1 ? int.Parse(a[1], CultureInfo.InvariantCulture) : 0;
        string got;
        Int128 back;
        switch (function)
        {
            case "roman": got = Numconv.WriteRoman((int)v); back = Numconv.ParseRoman(f[3]); break;
            case "cardinal": got = Numconv.WriteCardinal(v); back = Numconv.ParseCardinal(f[3]); break;
            case "ordinal": got = Numconv.WriteOrdinal((UInt128)v); back = v; break;
            case "ordinal_number": got = Numconv.WriteOrdinalNumber((UInt128)v); back = v; break;
            case "radix": got = Numconv.WriteRadix(v, radix); back = Numconv.ParseRadix(f[3], radix); break;
            case "negative_radix": got = Numconv.WriteNegativeRadix(v, radix); back = Numconv.ParseNegativeRadix(f[3], radix); break;
            case "balanced_ternary": got = Numconv.WriteBalancedTernary(v); back = Numconv.ParseBalancedTernary(f[3]); break;
            default: Check(false, "unknown function " + function); return;
        }
        Check(got == f[3], line + " gave " + got);
        Check(back == v, line + " read back " + back);
    }

    /// <summary>Given input the C library rejects, when a method runs, then an exception names kind and fields.</summary>
    private static void Errors()
    {
        NumconvException e = Rejected(() => Numconv.ParseRadix("2", 2));
        Check(e.Kind == NumconvErrorKind.Invalid && e.Argument.Length > 0 && e.Reason.Length > 0, "radix error detail");
        NumconvException r = Rejected(() => Numconv.WriteRoman(0));
        Check(r.Kind == NumconvErrorKind.Invalid || r.Kind == NumconvErrorKind.Overflow, "roman 0 kind " + r.Kind);
        NumconvException big = Rejected(() => Numconv.WriteRoman(70000));
        Check(big.Kind == NumconvErrorKind.Overflow && big.Argument == "value", "roman overflow");
        NumconvException b = Rejected(() => Numconv.WriteRadix(5, 1));
        Check(b.Kind != NumconvErrorKind.Internal, "base 1 kind " + b.Kind);
        Rejected(() => Numconv.ParseRoman(string.Empty));
        Check(Numconv.WriteCardinal(Int128.MinValue).StartsWith("minus", StringComparison.Ordinal), "min cardinal");
        Check(Numconv.WriteOrdinal(UInt128.MaxValue).Length > 100, "max ordinal");
    }

    private static NumconvException Rejected(Action call)
    {
        try
        {
            call();
        }
        catch (NumconvException e)
        {
            return e;
        }
        Check(false, "no exception");
        return new NumconvException(NumconvErrorKind.Internal, string.Empty, string.Empty, 0, 0);
    }

    /// <summary>Given four threads, when each replays the fixtures, then all agree.</summary>
    private static void Threads(string root)
    {
        Thread[] threads = Enumerable.Range(0, 4).Select(_ => new Thread(() => Replay(root))).ToArray();
        foreach (Thread t in threads) { t.Start(); }
        foreach (Thread t in threads) { t.Join(); }
    }

    /// <summary>Given the variable names a file, when the library loads, then the file exists.</summary>
    private static void Loader()
    {
        string? env = Environment.GetEnvironmentVariable("RICEMATH_NUMCONV_LIB");
        Check(string.IsNullOrEmpty(env) || File.Exists(env), "RICEMATH_NUMCONV_LIB names a missing file");
    }
}
