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

    private static String fileName() {
        String os = System.getProperty("os.name", "").toLowerCase(Locale.ROOT);
        if (os.contains("win")) {
            return "ricemath_numconv_capi.dll";
        }
        if (os.contains("mac")) {
            return "libricemath_numconv_capi.dylib";
        }
        return "libricemath_numconv_capi.so";
    }

    static SymbolLookup open() {
        Arena arena = Arena.global();
        String name = fileName();
        String path = System.getProperty(PROPERTY);
        if (path == null || path.isEmpty()) {
            path = System.getenv(ENVIRONMENT);
        }
        if (path != null && !path.isEmpty()) {
            try {
                return SymbolLookup.libraryLookup(Path.of(path), arena);
            } catch (IllegalArgumentException e) {
                throw new UnsatisfiedLinkError(message(name, path));
            }
        }
        try (InputStream in = Loader.class.getResourceAsStream("/native/" + name)) {
            if (in != null) {
                Path dir = Files.createTempDirectory("numconv");
                Path file = dir.resolve(name);
                Files.copy(in, file);
                file.toFile().deleteOnExit();
                dir.toFile().deleteOnExit();
                return SymbolLookup.libraryLookup(file, arena);
            }
        } catch (IOException | IllegalArgumentException e) {
            // The packed library failed. Try the system library path.
        }
        try {
            return SymbolLookup.libraryLookup(name, arena);
        } catch (IllegalArgumentException e) {
            throw new UnsatisfiedLinkError(message(name, null));
        }
    }

    private static String message(String name, String path) {
        String tried = path == null ? "" : " The file " + path + " did not load.";
        return "Cannot load the library " + name + "." + tried + " Set the system property " + PROPERTY
            + " or the environment variable " + ENVIRONMENT + " to the file " + name + ".";
    }
}
