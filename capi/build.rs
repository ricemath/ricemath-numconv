//! Build script that exposes Cargo target triples to the C API test crate.
fn main() {
    println!("cargo:rustc-env=NUMCONV_TARGET={}", std::env::var("TARGET").unwrap_or_default());
    println!("cargo:rustc-env=NUMCONV_HOST={}", std::env::var("HOST").unwrap_or_default());
}
