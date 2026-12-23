Plan: pack csharp/src as RiceMath.Numconv NuGet (metadata, readme, runtimes/<rid>/native from a staging dir),
add .github/workflows/nuget.yml (5 platforms as in c-release.yml; win-arm64 is not built), gate step packs and replays from the local folder.
c-release builds linux-x64/arm64, osx-x64/arm64, win-x64. No win-arm64: name it in csharp/README.md.
