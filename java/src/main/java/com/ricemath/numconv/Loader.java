package com.ricemath.numconv;

import java.io.IOException;
import java.io.InputStream;
import java.lang.foreign.Arena;
import java.lang.foreign.SymbolLookup;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Locale;

/** Finds the C library. Order: system property, environment variable, jar, system path. */
@SuppressWarnings("restricted")
final class Loader {
    static final String PROPERTY = "ricemath.numconv.lib";
    static final String ENVIRONMENT = "RICEMATH_NUMCONV_LIB";

    private Loader() {
    }

    private static String os() {
        String name = System.getProperty("os.name", "unknown").toLowerCase(Locale.ROOT);
        if (name.startsWith("windows")) {
            return "windows";
        }
        if (name.contains("mac") || name.equals("darwin")) {
            return "macos";
        }
        return name.startsWith("linux") ? "linux" : name;
    }

    private static String platform() {
        String arch = System.getProperty("os.arch", "unknown").toLowerCase(Locale.ROOT);
        arch = switch (arch) {
            case "amd64", "x86_64" -> "x86_64";
            case "arm64", "aarch64" -> "aarch64";
            default -> arch;
        };
        return os() + "-" + arch;
    }

    private static String fileName() {
        return switch (os()) {
            case "windows" -> "ricemath_numconv_capi.dll";
            case "macos" -> "libricemath_numconv_capi.dylib";
            default -> "libricemath_numconv_capi.so";
        };
    }

    private static void cleanup(Arena arena, Path file, Path dir) {
        arena.close();
        try {
            Files.deleteIfExists(file);
            Files.deleteIfExists(dir);
        } catch (IOException error) {
            // A locked library can remain until the operating system releases it.
            dir.toFile().deleteOnExit();
            file.toFile().deleteOnExit();
        }
    }

    static SymbolLookup open() {
        String name = fileName();
        String path = System.getProperty(PROPERTY);
        if (path == null || path.isEmpty()) {
            path = System.getenv(ENVIRONMENT);
        }
        if (path != null && !path.isEmpty()) {
            try {
                return SymbolLookup.libraryLookup(Path.of(path), Arena.global());
            } catch (IllegalArgumentException e) {
                throw new UnsatisfiedLinkError(message(name, path));
            }
        }
        String resource = "/native/" + platform() + "/" + name;
        try (InputStream in = Loader.class.getResourceAsStream(resource)) {
            if (in != null) {
                // The default permissions of a new temporary directory restrict access to its owner.
                Path dir = Files.createTempDirectory("numconv-");
                Path file = dir.resolve(name);
                Arena arena = Arena.ofShared();
                try {
                    Files.copy(in, file);
                    SymbolLookup library = SymbolLookup.libraryLookup(file, arena);
                    Runtime.getRuntime().addShutdownHook(new Thread(() -> cleanup(arena, file, dir)));
                    return library;
                } catch (IOException | RuntimeException | Error error) {
                    cleanup(arena, file, dir);
                    throw error;
                }
            }
        } catch (IOException | IllegalArgumentException error) {
            UnsatisfiedLinkError failure = new UnsatisfiedLinkError(message(name, resource));
            failure.initCause(error);
            throw failure;
        }
        try {
            return SymbolLookup.libraryLookup(name, Arena.global());
        } catch (IllegalArgumentException e) {
            throw new UnsatisfiedLinkError(message(name, null));
        }
    }

    private static String message(String name, String path) {
        String tried = path == null ? "" : " The file " + path + " did not load.";
        return "Cannot load the library for " + platform() + " (" + name + ")." + tried
            + " Set the system property " + PROPERTY + " or the environment variable " + ENVIRONMENT
            + " to the file " + name + ".";
    }
}
