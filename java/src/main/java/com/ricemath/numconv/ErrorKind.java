package com.ricemath.numconv;

/** The kind of an error that the C library reports. */
public enum ErrorKind {
    /** The text or a value breaks a rule of the function. */
    INVALID,
    /** A buffer or a length is wrong. */
    LENGTH,
    /** The result does not fit the integer type. */
    OVERFLOW,
    /** A required pointer was null. */
    NULL,
    /** An internal error of the C library. */
    INTERNAL;

    /** Maps a C status code to a kind. An unknown code gives {@link #INTERNAL}. */
    static ErrorKind fromCode(int code) {
        return switch (code) {
            case 1 -> INVALID;
            case 2 -> LENGTH;
            case 3 -> OVERFLOW;
            case 4 -> NULL;
            default -> INTERNAL;
        };
    }
}
