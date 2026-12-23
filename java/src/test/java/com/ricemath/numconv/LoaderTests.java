package com.ricemath.numconv;

/** Tests the error for a platform absent from the jar. */
public final class LoaderTests {
    private LoaderTests() {
    }

    /** Given an absent platform, when loading, then the error names it and the property.
     * @param args unused
     */
    public static void main(String[] args) {
        System.clearProperty(Loader.PROPERTY);
        System.setProperty("os.name", "AbsentOS");
        System.setProperty("os.arch", "absentarch");
        try {
            Loader.open();
            throw new AssertionError("absent platform loaded");
        } catch (UnsatisfiedLinkError error) {
            if (!error.getMessage().contains("absentos-absentarch")
                    || !error.getMessage().contains(Loader.PROPERTY)) {
                throw new AssertionError(error);
            }
        }
        System.out.println("Java absent platform PASS");
    }
}
