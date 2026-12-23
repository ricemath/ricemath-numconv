#!/usr/bin/env bash
# Build the C# binding, check its format and run the console tests. Run from the repository root.
set -euo pipefail
command -v dotnet >/dev/null || { echo "dotnet is required for the C# binding and is not installed"; exit 1; }
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
case "$(uname -s)" in
  Darwin) LIB=libricemath_numconv_capi.dylib ;;
  MINGW*|MSYS*|CYGWIN*) LIB=ricemath_numconv_capi.dll ;;
  *) LIB=libricemath_numconv_capi.so ;;
esac
mkdir -p target/csharp
NOSRC=target/csharp/nuget-empty
mkdir -p "$NOSRC"
dotnet build csharp/tests -o target/csharp/out --source "$NOSRC" -warnaserror
dotnet format csharp/tests/RiceMath.Numconv.Tests.csproj --verify-no-changes --no-restore
dotnet format csharp/src/RiceMath.Numconv.csproj --verify-no-changes --no-restore
RICEMATH_NUMCONV_LIB="$PWD/target/release/$LIB" dotnet target/csharp/out/RiceMath.Numconv.Tests.dll "$PWD"
