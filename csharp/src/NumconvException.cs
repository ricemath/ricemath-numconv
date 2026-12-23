using System;

namespace RiceMath.Numconv;

/// <summary>The kind of error that the C library reports.</summary>
public enum NumconvErrorKind
{
    /// <summary>The input is not valid.</summary>
    Invalid = 1,
    /// <summary>A length or a size is wrong.</summary>
    Length = 2,
    /// <summary>The value does not fit.</summary>
    Overflow = 3,
    /// <summary>A required pointer was null.</summary>
    Null = 4,
    /// <summary>An internal error.</summary>
    Internal = 5,
}

/// <summary>The one exception that the library throws for a rejected input.</summary>
public sealed class NumconvException : Exception
{
    /// <summary>Creates the exception from the fields of the C error detail.</summary>
    public NumconvException(NumconvErrorKind kind, string argument, string reason, long expected, long found)
        : base(kind + ": " + argument + ": " + reason)
    {
        Kind = kind;
        Argument = argument;
        Reason = reason;
        Expected = expected;
        Found = found;
    }

    /// <summary>The error kind.</summary>
    public NumconvErrorKind Kind { get; }

    /// <summary>The name of the argument at fault.</summary>
    public string Argument { get; }

    /// <summary>The rule that the input broke.</summary>
    public string Reason { get; }

    /// <summary>The expected size or limit.</summary>
    public long Expected { get; }

    /// <summary>The size or value found.</summary>
    public long Found { get; }
}
