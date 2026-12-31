package com.ricemath.numconv;

import java.io.IOException;
import java.math.BigInteger;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** Tests of the Java binding. Run with the repository root as the first argument. */
public final class NumconvTests {
    private NumconvTests() {
    }

    private static void check(boolean condition, String message) {
        if (!condition) {
            throw new AssertionError(message);
        }
    }

    private static String camel(String name) {
        StringBuilder out = new StringBuilder();
        boolean up = false;
        for (char c : name.toCharArray()) {
            if (c == '_') {
                up = true;
            } else {
                out.append(up ? Character.toUpperCase(c) : c);
                up = false;
            }
        }
        return out.toString();
    }

    /** Given each header function, when coverage runs, then it has a method or a named reason. */
    static void coverage(Path root) throws IOException {
        String header = Files.readString(root.resolve("capi/include/ricemath_numconv.h"));
        String readme = Files.readString(root.resolve("java/README.md"));
        String exceptions = Files.readString(root.resolve("docs/language-coverage.md"));
        Matcher m = Pattern.compile("rm_numconv_(\\w+)\\(").matcher(header);
        int count = 0;
        while (m.find()) {
            if (exceptions.lines().anyMatch(line -> line.startsWith("| java | `*")
                    && m.group(1).endsWith(line.split("`")[1].substring(1)))) {
                continue;
            }
            String method = camel(m.group(1));
            count++;
            boolean found = false;
            for (var candidate : Numconv.class.getDeclaredMethods()) {
                found |= candidate.getName().equals(method) && java.lang.reflect.Modifier.isPublic(candidate.getModifiers());
            }
            check(found, "no Java method for " + m.group(1));
            check(readme.contains("`" + method + "("), "README does not list " + method);
        }
        check(count == 26, "expected 26 header functions, found " + count);
    }

    private static int replay(Path root) throws IOException {
        List<String> lines = Files.readAllLines(root.resolve("tests/fixtures/values.tsv"));
        int count = 0;
        for (String line : lines.subList(2, lines.size())) {
            String[] f = line.split("\t", -1);
            String function = f[0];
            String[] args = f[1].split(";", -1);
            count++;
            if (function.startsWith("parse_")) {
                try {
                    switch (function) {
                        case "parse_roman" -> Numconv.parseRoman(args[0]);
                        default -> Numconv.parseCardinal(args[0]);
                    }
                    throw new AssertionError("accepted: " + line);
                } catch (NumconvException e) {
                    check(e.kind().name().equalsIgnoreCase(f[2]), "kind of " + line + ": " + e.kind());
                    check(!e.argument().isEmpty() && !e.reason().isEmpty(), "detail of " + line);
                }
                continue;
            }
            BigInteger v = new BigInteger(args[0]);
            String got;
            BigInteger back;
            switch (function) {
                case "roman" -> {
                    got = Numconv.writeRoman(v.intValueExact());
                    back = BigInteger.valueOf(Numconv.parseRoman(f[3]));
                }
                case "cardinal" -> {
                    got = Numconv.writeCardinal(v);
                    back = Numconv.parseCardinal(f[3]);
                }
                case "ordinal" -> {
                    got = Numconv.writeOrdinal(v);
                    back = v;
                }
                case "ordinal_number" -> {
                    got = Numconv.writeOrdinalNumber(v);
                    back = v;
                }
                case "radix" -> {
                    got = Numconv.writeRadix(v, Integer.parseInt(args[1]));
                    back = Numconv.parseRadix(f[3], Integer.parseInt(args[1]));
                }
                case "negative_radix" -> {
                    got = Numconv.writeNegativeRadix(v, Integer.parseInt(args[1]));
                    back = Numconv.parseNegativeRadix(f[3], Integer.parseInt(args[1]));
                }
                case "balanced_ternary" -> {
                    got = Numconv.writeBalancedTernary(v);
                    back = Numconv.parseBalancedTernary(f[3]);
                }
                default -> throw new AssertionError("unknown function " + function);
            }
            check(got.equals(f[3]), line + " gave " + got);
            check(back.equals(v), line + " read back " + back);
        }
        check(count > 4000, "too few fixtures: " + count);
        return count;
    }

    private static boolean same(Numconv.Fraction got, String text) {
        String[] p = text.split("/");
        return got.numerator().equals(new BigInteger(p[0])) && got.denominator().equals(new BigInteger(p[1]));
    }

    private static long u64(String text) {
        return Long.parseUnsignedLong(text);
    }

    /** The functions whose second field is a u64 denominator. */
    private static boolean denominatorFunction(String name) {
        return switch (name) {
            case "best_fraction", "best_fraction_text", "nearest_fraction_of", "nearest_fraction_error",
                "write_feet_inches" -> true;
            default -> false;
        };
    }

    /** Calls the function with the denominator of the row, for a row that the binding must reject. */
    private static void denominatorCall(String name, String[] a) {
        double x = a.length > 0 && !name.endsWith("_text") ? Double.parseDouble(a[0]) : 0.0;
        switch (name) {
            case "best_fraction" -> Numconv.bestFraction(x, u64(a[1]));
            case "best_fraction_text" -> Numconv.bestFractionText(a[0], u64(a[1]));
            case "nearest_fraction_of" -> Numconv.nearestFractionOf(x, u64(a[1]));
            case "nearest_fraction_error" -> Numconv.nearestFractionError(x, u64(a[1]));
            default -> Numconv.writeFeetInches(x, u64(a[1]));
        }
    }

    /** Given the fraction rows, when each function runs, then it agrees with the oracle. */
    static int fractionReplay(Path root) throws IOException {
        List<String> lines = Files.readAllLines(root.resolve("tests/fixtures/fraction.tsv"));
        int count = 0;
        for (String line : lines.subList(2, lines.size())) {
            String[] f = line.split("\t", -1);
            String[] a = f[1].split(";", -1);
            String value = f[3];
            count++;
            if (denominatorFunction(f[0]) && Long.parseUnsignedLong(a[1]) < 0) {
                // A denominator above Long.MAX_VALUE does not fit a Java long. The documented
                // limit is an OVERFLOW error, and the row checks that error.
                check(rejected(() -> denominatorCall(f[0], a)).kind() == ErrorKind.OVERFLOW, line);
                continue;
            }
            switch (f[0]) {
                case "decimal_text_to_fraction" -> check(same(Numconv.decimalTextToFraction(f[1]), value), line);
                case "float_to_fraction_exact" ->
                    check(same(Numconv.floatToFractionExact(Double.parseDouble(f[1])), value), line);
                case "best_fraction" -> {
                    double x = Double.parseDouble(a[0]);
                    Numconv.Fraction got = Numconv.bestFraction(x, u64(a[1]));
                    boolean any = false;
                    for (String v : value.split("\\|")) {
                        any |= same(got, v);
                    }
                    check(any, line);
                    Numconv.Fraction exact = Numconv.floatToFractionExact(x);
                    check(Numconv.bestFractionExact(exact.numerator(), exact.denominator(), u64(a[1])).equals(got),
                        "exact " + line);
                }
                case "best_fraction_text" -> check(same(Numconv.bestFractionText(a[0], u64(a[1])), value), line);
                case "nearest_fraction_of" -> {
                    Numconv.Parts p = Numconv.nearestFractionOf(Double.parseDouble(a[0]), u64(a[1]));
                    check((p.whole() + "," + p.numerator() + "," + p.denominator()).equals(value), line);
                }
                case "nearest_fraction_error" -> {
                    double x = Double.parseDouble(a[0]);
                    double got = Numconv.nearestFractionError(x, u64(a[1]));
                    check(Math.abs(got - Double.parseDouble(value)) <= 1e-15 * Math.abs(x) + 1e-300, line);
                }
                case "write_feet_inches" ->
                    check(Numconv.writeFeetInches(Double.parseDouble(a[0]), u64(a[1])).equals(value), line);
                case "write_mixed" -> {
                    BigInteger n = new BigInteger(a[0]);
                    BigInteger d = new BigInteger(a[1]);
                    check(Numconv.writeMixed(n, d).equals(value), line);
                    Numconv.Fraction back = Numconv.parseFraction(Numconv.writeFraction(n, d));
                    check(back.numerator().multiply(d).equals(n.multiply(back.denominator())), "round trip " + line);
                }
                case "parse_fraction" -> {
                    if (f[2].isEmpty()) {
                        check(same(Numconv.parseFraction(f[1]), value), line);
                    } else {
                        check(rejected(() -> Numconv.parseFraction(f[1])).kind() == ErrorKind.INVALID, line);
                    }
                }
                case "is_terminating_decimal" ->
                    check(Numconv.isTerminatingDecimal(new BigInteger(f[1])) == value.equals("true"), line);
                case "decimal_digits_needed" ->
                    check(Numconv.decimalDigitsNeeded(new BigInteger(f[1])) == Long.parseLong(value), line);
                case "fraction_to_decimal_text" -> {
                    Numconv.Rounding mode = switch (a[3]) {
                        case "half-even" -> Numconv.Rounding.HALF_EVEN;
                        case "half-up" -> Numconv.Rounding.HALF_UP;
                        default -> Numconv.Rounding.TOWARD_ZERO;
                    };
                    Numconv.DecimalText got = Numconv.fractionToDecimalText(new BigInteger(a[0]),
                        new BigInteger(a[1]), Integer.parseInt(a[2]), mode);
                    check(got.text().equals(value) && got.exact() == f[4].equals("exact"), line);
                }
                default -> throw new AssertionError("unknown fraction function " + f[0]);
            }
        }
        check(count > 1000, "too few fraction fixtures: " + count);
        return count;
    }

    /** Given invalid fraction input, when called, then the exception names kind and fields. */
    static void fractionErrors() {
        NumconvException e = rejected(() -> Numconv.parseFraction("1/0"));
        check(e.kind() == ErrorKind.INVALID && !e.argument().isEmpty() && !e.reason().isEmpty(), "1/0: " + e);
        rejected(() -> Numconv.bestFraction(Double.NaN, 10));
        rejected(() -> Numconv.bestFraction(1.5, 0));
        rejected(() -> Numconv.decimalDigitsNeeded(BigInteger.valueOf(3)));
        e = rejected(() -> Numconv.writeMixed(BigInteger.ONE.shiftLeft(127), BigInteger.ONE));
        check(e.kind() == ErrorKind.OVERFLOW, "mixed overflow: " + e);
    }

    private static NumconvException rejected(Runnable call) {
        try {
            call.run();
        } catch (NumconvException e) {
            return e;
        }
        throw new AssertionError("no exception");
    }

    /** Given input that the C library rejects, when called, then the exception names kind and fields. */
    static void errors() {
        NumconvException e = rejected(() -> Numconv.parseRadix("2", 2));
        check(e.kind() == ErrorKind.INVALID && !e.argument().isEmpty() && !e.reason().isEmpty(), "invalid: " + e);
        e = rejected(() -> Numconv.writeRadix(5, 1));
        check(e.kind() == ErrorKind.INVALID, "base 1: " + e);
        e = rejected(() -> Numconv.writeRoman(0));
        check(e.kind() == ErrorKind.INVALID, "roman 0: " + e);
        e = rejected(() -> Numconv.writeOrdinal(-1));
        check(e.kind() == ErrorKind.OVERFLOW && e.argument().equals("value"), "negative ordinal: " + e);
        e = rejected(() -> Numconv.writeCardinal(BigInteger.ONE.shiftLeft(127)));
        check(e.kind() == ErrorKind.OVERFLOW, "too large: " + e);
        e = rejected(() -> Numconv.parseRadix("1" + "0".repeat(200), 10));
        check(e.kind() == ErrorKind.OVERFLOW, "parse overflow: " + e);
        e = rejected(() -> Numconv.writeRoman(70000));
        check(e.kind() == ErrorKind.OVERFLOW, "roman range: " + e);
        check(Numconv.writeCardinal(42).equals("forty-two"), "process still works");
    }

    /** Given four threads, when each replays the fixtures, then the results agree. */
    static void threads(Path root) throws Exception {
        ExecutorService pool = Executors.newFixedThreadPool(4);
        try {
            List<Future<Integer>> results = new ArrayList<>();
            for (int i = 0; i < 4; i++) {
                results.add(pool.submit(() -> replay(root)));
            }
            int first = results.get(0).get();
            for (Future<Integer> r : results) {
                check(r.get() == first, "thread result differs");
            }
        } finally {
            pool.shutdown();
        }
    }

    /**
     * Runs all tests.
     *
     * @param args the repository root
     * @throws Exception when a test fails
     */
    public static void main(String[] args) throws Exception {
        Path root = Path.of(args.length > 0 ? args[0] : ".");
        coverage(root);
        System.out.println("coverage ok");
        System.out.println("replay ok: " + replay(root));
        System.out.println("fraction replay ok: " + fractionReplay(root));
        errors();
        fractionErrors();
        System.out.println("errors ok");
        threads(root);
        System.out.println("threads ok");
        System.out.println("JAVA TESTS PASS");
    }
}
