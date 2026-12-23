package com.ricemath.numconv;

import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.Linker;
import java.lang.foreign.MemoryLayout;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.SymbolLookup;
import java.lang.foreign.ValueLayout;
import java.lang.invoke.MethodHandle;
import java.math.BigInteger;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;

/**
 * Converts whole numbers to text and text to whole numbers with the C library.
 *
 * <p>All integer values and bases have no units. Values of 128 bits use {@link BigInteger}.
 * Every method uses its own confined arena and keeps no memory after the call, so the methods
 * are safe to call from more than one thread. A failure throws {@link NumconvException}.
 */
@SuppressWarnings("restricted")
public final class Numconv {
    private static final BigInteger I128_MIN = BigInteger.ONE.shiftLeft(127).negate();
    private static final BigInteger I128_MAX = BigInteger.ONE.shiftLeft(127).subtract(BigInteger.ONE);
    private static final BigInteger U128_MAX = BigInteger.ONE.shiftLeft(128).subtract(BigInteger.ONE);

    private static final ValueLayout.OfLong LONG = ValueLayout.JAVA_LONG;
    private static final ValueLayout.OfInt INT = ValueLayout.JAVA_INT;
    private static final ValueLayout PTR = ValueLayout.ADDRESS;
    private static final MemoryLayout I128 = MemoryLayout.structLayout(LONG.withName("high"), LONG.withName("low"));
    private static final MemoryLayout DETAIL = MemoryLayout.structLayout(
        INT.withName("kind"), MemoryLayout.paddingLayout(4), PTR.withName("argument"),
        LONG.withName("argument_len"), PTR.withName("reason"), LONG.withName("reason_len"),
        LONG.withName("expected"), LONG.withName("found"));

    private static final Map<String, MethodHandle> HANDLES = new HashMap<>();

    static {
        SymbolLookup lookup = Loader.open();
        Linker linker = Linker.nativeLinker();
        // write_*: value, [base], out, size, needed, detail
        handle(lookup, linker, "write_roman", ValueLayout.JAVA_SHORT, false);
        for (String name : new String[] {"write_cardinal", "write_ordinal", "write_ordinal_number",
            "write_balanced_ternary"}) {
            handle(lookup, linker, name, I128, false);
        }
        for (String name : new String[] {"write_radix", "write_negative_radix"}) {
            handle(lookup, linker, name, I128, true);
        }
        // parse_*: input, length, [base], out, detail
        for (String name : new String[] {"parse_roman", "parse_cardinal", "parse_balanced_ternary"}) {
            parseHandle(lookup, linker, name, false);
        }
        for (String name : new String[] {"parse_radix", "parse_negative_radix"}) {
            parseHandle(lookup, linker, name, true);
        }
    }

    private Numconv() {
    }

    private static void handle(SymbolLookup lookup, Linker linker, String name, MemoryLayout value, boolean base) {
        MemoryLayout[] args = base
            ? new MemoryLayout[] {value, INT, PTR, LONG, PTR, PTR}
            : new MemoryLayout[] {value, PTR, LONG, PTR, PTR};
        HANDLES.put(name, linker.downcallHandle(lookup.find("rm_numconv_" + name).orElseThrow(),
            FunctionDescriptor.of(INT, args)));
    }

    private static void parseHandle(SymbolLookup lookup, Linker linker, String name, boolean base) {
        MemoryLayout[] args = base
            ? new MemoryLayout[] {PTR, LONG, INT, PTR, PTR}
            : new MemoryLayout[] {PTR, LONG, PTR, PTR};
        HANDLES.put(name, linker.downcallHandle(lookup.find("rm_numconv_" + name).orElseThrow(),
            FunctionDescriptor.of(INT, args)));
    }

    private static NumconvException failure(int status, MemorySegment detail) {
        ErrorKind kind = ErrorKind.fromCode(status);
        String argument = text(detail, 8, 16);
        String reason = text(detail, 24, 32);
        long expected = detail.get(LONG, 40);
        long found = detail.get(LONG, 48);
        return new NumconvException(kind, argument, reason, expected, found);
    }

    private static String text(MemorySegment detail, long pointerOffset, long lengthOffset) {
        MemorySegment pointer = detail.get(ValueLayout.ADDRESS, pointerOffset);
        long length = detail.get(LONG, lengthOffset);
        if (pointer.equals(MemorySegment.NULL) || length == 0) {
            return "";
        }
        return new String(pointer.reinterpret(length).toArray(ValueLayout.JAVA_BYTE), StandardCharsets.UTF_8);
    }

    private static Object invoke(String name, Object... args) {
        try {
            return HANDLES.get(name).invokeWithArguments(args);
        } catch (RuntimeException | Error e) {
            throw e;
        } catch (Throwable e) {
            throw new IllegalStateException(e);
        }
    }

    private static NumconvException overflow(String argument, String reason) {
        return new NumconvException(ErrorKind.OVERFLOW, argument, reason, 0, 0);
    }

    private static MemorySegment i128(Arena arena, BigInteger value) {
        if (value.compareTo(I128_MIN) < 0 || value.compareTo(I128_MAX) > 0) {
            throw overflow("value", "does not fit a signed 128-bit integer");
        }
        return pair(arena, value);
    }

    private static MemorySegment u128(Arena arena, BigInteger value) {
        if (value.signum() < 0 || value.compareTo(U128_MAX) > 0) {
            throw overflow("value", "does not fit an unsigned 128-bit integer");
        }
        return pair(arena, value);
    }

    private static MemorySegment pair(Arena arena, BigInteger value) {
        MemorySegment segment = arena.allocate(I128);
        segment.set(LONG, 0, value.shiftRight(64).longValue());
        segment.set(LONG, 8, value.longValue());
        return segment;
    }

    private static BigInteger readI128(MemorySegment segment) {
        return BigInteger.valueOf(segment.get(LONG, 0)).shiftLeft(64)
            .add(new BigInteger(Long.toUnsignedString(segment.get(LONG, 8))));
    }

    private static String write(String name, BigInteger value, boolean unsigned, Integer base) {
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment in = unsigned ? u128(arena, value) : i128(arena, value);
            MemorySegment needed = arena.allocate(LONG);
            MemorySegment detail = arena.allocate(DETAIL);
            int status = call(name, in, base, MemorySegment.NULL, 0L, needed, detail);
            if (status != 0) {
                throw failure(status, detail);
            }
            long length = needed.get(LONG, 0);
            MemorySegment out = arena.allocate(Math.max(length, 1));
            status = call(name, in, base, out, length, needed, detail);
            if (status != 0) {
                throw failure(status, detail);
            }
            return new String(out.asSlice(0, length).toArray(ValueLayout.JAVA_BYTE), StandardCharsets.UTF_8);
        }
    }

    private static int call(String name, MemorySegment value, Integer base, MemorySegment out, long size,
        MemorySegment needed, MemorySegment detail) {
        if (base == null) {
            return (Integer) invoke(name, value, out, size, needed, detail);
        }
        return (Integer) invoke(name, value, base, out, size, needed, detail);
    }

    private static MemorySegment utf8(Arena arena, String text, long[] length) {
        byte[] bytes = text.getBytes(StandardCharsets.UTF_8);
        length[0] = bytes.length;
        MemorySegment segment = arena.allocate(Math.max(bytes.length, 1));
        MemorySegment.copy(bytes, 0, segment, ValueLayout.JAVA_BYTE, 0, bytes.length);
        return segment;
    }

    private static BigInteger parse(String name, String text, Integer base) {
        try (Arena arena = Arena.ofConfined()) {
            long[] length = new long[1];
            MemorySegment in = utf8(arena, text, length);
            MemorySegment out = arena.allocate(I128);
            MemorySegment detail = arena.allocate(DETAIL);
            int status = base == null
                ? (Integer) invoke(name, in, length[0], out, detail)
                : (Integer) invoke(name, in, length[0], base, out, detail);
            if (status != 0) {
                throw failure(status, detail);
            }
            return readI128(out);
        }
    }

    /**
     * Writes a Roman numeral.
     *
     * @param value the number, 1 to 3999
     * @return the numeral
     * @throws NumconvException when the value is out of range
     */
    public static String writeRoman(int value) {
        if (value < 0 || value > 65535) {
            throw overflow("value", "does not fit an unsigned 16-bit integer");
        }
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment needed = arena.allocate(LONG);
            MemorySegment detail = arena.allocate(DETAIL);
            MemorySegment out = arena.allocate(32);
            short raw = (short) value;
            int status = (Integer) invoke("write_roman", raw, out, 32L, needed, detail);
            if (status != 0) {
                throw failure(status, detail);
            }
            return new String(out.asSlice(0, needed.get(LONG, 0)).toArray(ValueLayout.JAVA_BYTE),
                StandardCharsets.UTF_8);
        }
    }

    /**
     * Reads a strict Roman numeral.
     *
     * @param text the numeral
     * @return the number
     * @throws NumconvException when the text is not a standard numeral
     */
    public static int parseRoman(String text) {
        try (Arena arena = Arena.ofConfined()) {
            long[] length = new long[1];
            MemorySegment in = utf8(arena, text, length);
            MemorySegment out = arena.allocate(2);
            MemorySegment detail = arena.allocate(DETAIL);
            int status = (Integer) invoke("parse_roman", in, length[0], out, detail);
            if (status != 0) {
                throw failure(status, detail);
            }
            return Short.toUnsignedInt(out.get(ValueLayout.JAVA_SHORT, 0));
        }
    }

    /**
     * Writes the English name of a number, such as {@code forty-two}.
     *
     * @param value a signed 128-bit integer
     * @return the name
     */
    public static String writeCardinal(BigInteger value) {
        return write("write_cardinal", value, false, null);
    }

    /**
     * Writes the English name of a number.
     *
     * @param value the number
     * @return the name
     */
    public static String writeCardinal(long value) {
        return writeCardinal(BigInteger.valueOf(value));
    }

    /**
     * Reads the exact form that {@link #writeCardinal(BigInteger)} gives.
     *
     * @param text the English name
     * @return the number
     */
    public static BigInteger parseCardinal(String text) {
        return parse("parse_cardinal", text, null);
    }

    /**
     * Writes an English ordinal name, such as {@code twenty-first}.
     *
     * @param value an unsigned 128-bit integer
     * @return the name
     */
    public static String writeOrdinal(BigInteger value) {
        return write("write_ordinal", value, true, null);
    }

    /**
     * Writes an English ordinal name.
     *
     * @param value the number, 0 or more
     * @return the name
     */
    public static String writeOrdinal(long value) {
        return writeOrdinal(BigInteger.valueOf(value));
    }

    /**
     * Writes an ordinal with digits, such as {@code 21st}.
     *
     * @param value an unsigned 128-bit integer
     * @return the text
     */
    public static String writeOrdinalNumber(BigInteger value) {
        return write("write_ordinal_number", value, true, null);
    }

    /**
     * Writes an ordinal with digits.
     *
     * @param value the number, 0 or more
     * @return the text
     */
    public static String writeOrdinalNumber(long value) {
        return writeOrdinalNumber(BigInteger.valueOf(value));
    }

    /**
     * Writes a number in a base from 2 to 36.
     *
     * @param value a signed 128-bit integer
     * @param base the base, 2 to 36
     * @return the digits
     */
    public static String writeRadix(BigInteger value, int base) {
        return write("write_radix", value, false, base);
    }

    /**
     * Writes a number in a base from 2 to 36.
     *
     * @param value the number
     * @param base the base, 2 to 36
     * @return the digits
     */
    public static String writeRadix(long value, int base) {
        return writeRadix(BigInteger.valueOf(value), base);
    }

    /**
     * Reads digits in a base from 2 to 36.
     *
     * @param text the digits
     * @param base the base, 2 to 36
     * @return the number
     */
    public static BigInteger parseRadix(String text, int base) {
        return parse("parse_radix", text, base);
    }

    /**
     * Writes a number in the base minus {@code base}.
     *
     * @param value a signed 128-bit integer
     * @param base the size of the base, 2 to 36
     * @return the digits
     */
    public static String writeNegativeRadix(BigInteger value, int base) {
        return write("write_negative_radix", value, false, base);
    }

    /**
     * Writes a number in the base minus {@code base}.
     *
     * @param value the number
     * @param base the size of the base, 2 to 36
     * @return the digits
     */
    public static String writeNegativeRadix(long value, int base) {
        return writeNegativeRadix(BigInteger.valueOf(value), base);
    }

    /**
     * Reads digits in the base minus {@code base}.
     *
     * @param text the digits
     * @param base the size of the base, 2 to 36
     * @return the number
     */
    public static BigInteger parseNegativeRadix(String text, int base) {
        return parse("parse_negative_radix", text, base);
    }

    /**
     * Writes balanced ternary with the digits {@code -}, {@code 0} and {@code +}.
     *
     * @param value a signed 128-bit integer
     * @return the digits
     */
    public static String writeBalancedTernary(BigInteger value) {
        return write("write_balanced_ternary", value, false, null);
    }

    /**
     * Writes balanced ternary.
     *
     * @param value the number
     * @return the digits
     */
    public static String writeBalancedTernary(long value) {
        return writeBalancedTernary(BigInteger.valueOf(value));
    }

    /**
     * Reads balanced ternary.
     *
     * @param text the digits
     * @return the number
     */
    public static BigInteger parseBalancedTernary(String text) {
        return parse("parse_balanced_ternary", text, null);
    }
}
