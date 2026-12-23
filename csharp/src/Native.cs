using System;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;

namespace RiceMath.Numconv;

/// <summary>A signed 128-bit value as the C library passes it.</summary>
[StructLayout(LayoutKind.Sequential)]
internal readonly record struct RmI128(long High, ulong Low);

/// <summary>An unsigned 128-bit value as the C library passes it.</summary>
[StructLayout(LayoutKind.Sequential)]
internal readonly record struct RmU128(ulong High, ulong Low);

/// <summary>The C error detail.</summary>
[StructLayout(LayoutKind.Sequential)]
internal unsafe struct RmDetail
{
    public int Kind;
    public byte* Argument;
    public nuint ArgumentLen;
    public byte* Reason;
    public nuint ReasonLen;
    public nuint Expected;
    public nuint Found;
}

internal static unsafe partial class Native
{
    internal const string Library = "ricemath_numconv_capi";
    internal const string EnvName = "RICEMATH_NUMCONV_LIB";

    private static int registered;

    internal static void EnsureResolver()
    {
        if (System.Threading.Interlocked.Exchange(ref registered, 1) == 0)
        {
            NativeLibrary.SetDllImportResolver(typeof(Native).Assembly, Resolve);
        }
    }

    internal static string FileName =>
        OperatingSystem.IsWindows() ? "ricemath_numconv_capi.dll"
        : OperatingSystem.IsMacOS() ? "libricemath_numconv_capi.dylib"
        : "libricemath_numconv_capi.so";

    private static IntPtr Resolve(string name, Assembly assembly, DllImportSearchPath? path)
    {
        if (name != Library)
        {
            return IntPtr.Zero;
        }
        string? env = Environment.GetEnvironmentVariable(EnvName);
        if (!string.IsNullOrEmpty(env))
        {
            if (NativeLibrary.TryLoad(env, out IntPtr handle))
            {
                return handle;
            }
            throw new DllNotFoundException(EnvName + " names \"" + env + "\", which cannot be loaded. Expected file: " + FileName);
        }
        string packaged = Path.Combine(AppContext.BaseDirectory, FileName);
        if (File.Exists(packaged) && NativeLibrary.TryLoad(packaged, out IntPtr packagedHandle))
        {
            return packagedHandle;
        }
        string packagedRid = Path.Combine(AppContext.BaseDirectory, "runtimes", RuntimeInformation.RuntimeIdentifier, "native", FileName);
        if (File.Exists(packagedRid) && NativeLibrary.TryLoad(packagedRid, out IntPtr ridHandle))
        {
            return ridHandle;
        }
        if (NativeLibrary.TryLoad(FileName, assembly, path, out IntPtr systemHandle))
        {
            return systemHandle;
        }
        throw new DllNotFoundException("The C library was not found. Set " + EnvName + " to the full path of " + FileName + ".");
    }

    [LibraryImport(Library, EntryPoint = "rm_numconv_write_roman")]
    internal static partial int WriteRoman(ushort value, byte* output, nuint size, nuint* needed, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_write_cardinal")]
    internal static partial int WriteCardinal(RmI128 value, byte* output, nuint size, nuint* needed, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_write_ordinal")]
    internal static partial int WriteOrdinal(RmU128 value, byte* output, nuint size, nuint* needed, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_write_ordinal_number")]
    internal static partial int WriteOrdinalNumber(RmU128 value, byte* output, nuint size, nuint* needed, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_write_radix")]
    internal static partial int WriteRadix(RmI128 value, uint radix, byte* output, nuint size, nuint* needed, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_write_negative_radix")]
    internal static partial int WriteNegativeRadix(RmI128 value, uint radix, byte* output, nuint size, nuint* needed, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_write_balanced_ternary")]
    internal static partial int WriteBalancedTernary(RmI128 value, byte* output, nuint size, nuint* needed, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_parse_roman")]
    internal static partial int ParseRoman(byte* input, nuint length, ushort* output, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_parse_cardinal")]
    internal static partial int ParseCardinal(byte* input, nuint length, RmI128* output, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_parse_radix")]
    internal static partial int ParseRadix(byte* input, nuint length, uint radix, RmI128* output, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_parse_negative_radix")]
    internal static partial int ParseNegativeRadix(byte* input, nuint length, uint radix, RmI128* output, RmDetail* detail);

    [LibraryImport(Library, EntryPoint = "rm_numconv_parse_balanced_ternary")]
    internal static partial int ParseBalancedTernary(byte* input, nuint length, RmI128* output, RmDetail* detail);
}
