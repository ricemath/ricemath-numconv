package com.ricemath.numconv;

/** An error from the library. It holds the fields of the C error detail. */
public final class NumconvException extends RuntimeException {
    private static final long serialVersionUID = 1L;

    /** The error kind. */
    private final ErrorKind kind;
    /** The argument name. */
    private final String argument;
    /** The rule that failed. */
    private final String reason;
    /** The expected size. */
    private final long expected;
    /** The size found. */
    private final long found;

    /**
     * Creates an error.
     *
     * @param kind the error kind
     * @param argument the name of the argument that has the problem
     * @param reason the rule that failed
     * @param expected the expected size, or 0
     * @param found the size found, or 0
     */
    public NumconvException(ErrorKind kind, String argument, String reason, long expected, long found) {
        super(kind + ": " + argument + ": " + reason);
        this.kind = kind;
        this.argument = argument;
        this.reason = reason;
        this.expected = expected;
        this.found = found;
    }

    /**
     * Returns the error kind.
     *
     * @return the kind
     */
    public ErrorKind kind() {
        return kind;
    }

    /**
     * Returns the name of the argument that has the problem.
     *
     * @return the argument name
     */
    public String argument() {
        return argument;
    }

    /**
     * Returns the rule that failed.
     *
     * @return the reason
     */
    public String reason() {
        return reason;
    }

    /**
     * Returns the expected size, or 0.
     *
     * @return the expected size
     */
    public long expected() {
        return expected;
    }

    /**
     * Returns the size found, or 0.
     *
     * @return the size found
     */
    public long found() {
        return found;
    }
}
