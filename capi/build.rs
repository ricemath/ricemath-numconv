//! Build script that exposes Cargo target triples and sets the Linux shared library name.

fn main() {
    let target = std::env::var("TARGET").unwrap_or_default();
    let host = std::env::var("HOST").unwrap_or_default();
    println!("cargo:rustc-env=NUMCONV_TARGET={target}");
    println!("cargo:rustc-env=NUMCONV_HOST={host}");
    if target.contains("linux") && target.contains("gnu") {
        println!("cargo:rustc-cdylib-link-arg=-Wl,-soname,libricemath_numconv_capi.so");
    }
}
