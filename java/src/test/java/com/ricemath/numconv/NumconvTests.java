package com.ricemath.numconv;

import java.io.IOException;
import java.math.BigInteger;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** Tests of the Java binding. Run with the repository root as the first argument. */
public final class NumconvTests {
    /** Functions of the header that have no Java method, each with its reason in java/README.md. */
    private static final Set<String> EXCEPTIONS = Set.of("decimal_text_to_fraction", "float_to_fraction_exact",
        "best_fraction", "best_fraction_exact", "best_fraction_text", "nearest_fraction_of",
        "nearest_fraction_error", "write_mixed", "write_fraction", "parse_fraction",
        "is_terminating_decimal", "decimal_digits_needed", "fraction_to_decimal_text", "write_feet_inches");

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
        Matcher m = Pattern.compile("rm_numconv_(\\w+)\\(").matcher(header);
        int count = 0;
        while (m.find()) {
            String method = camel(m.group(1));
            count++;
            boolean found = false;
            for (var candidate : Numconv.class.getDeclaredMethods()) {
                found |= candidate.getName().equals(method) && java.lang.reflect.Modifier.isPublic(candidate.getModifiers());
            }
            check(found || EXCEPTIONS.contains(m.group(1)), "no Java method for " + m.group(1));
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
        errors();
        System.out.println("errors ok");
        threads(root);
        System.out.println("threads ok");
        System.out.println("JAVA TESTS PASS");
    }
}
