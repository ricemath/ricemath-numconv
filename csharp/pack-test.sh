#!/usr/bin/env bash
# Pack the C# binding with this platform's C library into target/csharp/pkg, then build and run the
# replay against that package alone. No library variable is set. Run from the repository root.
# With NUMCONV_NATIVE_DIR set, that folder (holding runtimes/<rid>/native/) is packed as it is.
set -euo pipefail
command -v dotnet >/dev/null || { echo "dotnet is required for the C# package and is not installed"; exit 1; }
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) RID=osx-arm64; LIB=libricemath_numconv_capi.dylib ;;
  Darwin-*) RID=osx-x64; LIB=libricemath_numconv_capi.dylib ;;
  MINGW*|MSYS*|CYGWIN*) RID=win-x64; LIB=ricemath_numconv_capi.dll ;;
  Linux-aarch64|Linux-arm64) RID=linux-arm64; LIB=libricemath_numconv_capi.so ;;
  *) RID=linux-x64; LIB=libricemath_numconv_capi.so ;;
esac
VERSION=$(sed -n 's/^version = "\([^"]*\)"/\1/p' Cargo.toml | head -n 1)
[ -n "$VERSION" ] || { echo "no version in Cargo.toml"; exit 1; }
NOSRC=target/csharp/nuget-empty
mkdir -p "$NOSRC"
rm -rf target/csharp/pkg target/csharp/pkgtest target/csharp/pkgcache
mkdir -p target/csharp/pkg
if [ -n "${NUMCONV_NATIVE_DIR:-}" ]; then
  NATIVE="$NUMCONV_NATIVE_DIR"
else
  NATIVE="$PWD/target/csharp/native"
  rm -rf "$NATIVE"
  mkdir -p "$NATIVE/runtimes/$RID/native"
  cp "target/release/$LIB" "$NATIVE/runtimes/$RID/native/"
fi
dotnet pack csharp/src/RiceMath.Numconv.csproj -c Release -o target/csharp/pkg \
  -p:NumconvVersion="$VERSION" -p:NativeDir="$NATIVE" --source "$NOSRC" -warnaserror
PKG="target/csharp/pkg/RiceMath.Numconv.$VERSION.nupkg"
[ -f "$PKG" ] || { echo "package $PKG is missing"; exit 1; }
SPEC=$(unzip -p "$PKG" RiceMath.Numconv.nuspec)
for field in "<id>RiceMath.Numconv</id>" "<version>$VERSION</version>" '<license type="expression">MIT OR Apache-2.0</license>' "<readme>README.md</readme>" '<repository type="git" url="https://github.com/ricemath/ricemath-numconv"'; do
  printf '%s' "$SPEC" | grep -qF "$field" || { echo "nuspec lacks $field"; exit 1; }
done
if printf '%s' "$SPEC" | grep -q '<dependency '; then echo "package has a dependency"; exit 1; fi
LISTING=$(unzip -l "$PKG")
printf '%s' "$LISTING" | grep -q "runtimes/$RID/native/$LIB" || { echo "package lacks the C library"; exit 1; }
dotnet build csharp/package-test -c Release -o target/csharp/pkgtest -p:NumconvVersion="$VERSION" \
  --source "$PWD/target/csharp/pkg" --packages target/csharp/pkgcache -warnaserror
env -u RICEMATH_NUMCONV_LIB dotnet target/csharp/pkgtest/RiceMath.Numconv.PackageTest.dll "$PWD"
