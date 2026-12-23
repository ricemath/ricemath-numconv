//! Checks of the `NuGet` workflow file and the package metadata.

use std::fs;

fn read(path: &str) -> String {
    fs::read_to_string(format!("{}/{path}", env!("CARGO_MANIFEST_DIR"))).unwrap()
}

#[test]
fn each_action_has_a_full_commit_id_and_no_other_repository_workflow() {
    let text = read(".github/workflows/nuget.yml");
    let mut count = 0;
    for line in text.lines() {
        let Some(rest) = line.trim().strip_prefix("- uses:") else {
            continue;
        };
        let reference = rest.split_whitespace().next().unwrap();
        let (_, id) = reference.split_once('@').unwrap();
        assert_eq!(id.len(), 40, "{line}");
        assert!(id.bytes().all(|b| b.is_ascii_hexdigit()), "{line}");
        count += 1;
    }
    assert!(count >= 5);
    assert!(!text.contains("uses: ricemath/"));
}

#[test]
fn only_a_version_tag_publishes() {
    let text = read(".github/workflows/nuget.yml");
    assert!(text.contains("tags: ['v*']"));
    assert!(text.contains("environment: nuget"));
    let publish = text.split("  publish:").nth(1).unwrap();
    assert!(publish.contains("startsWith(github.ref, 'refs/tags/v')"));
    assert!(publish.contains("github.event_name == 'push'"));
    assert_eq!(text.matches("dotnet nuget push").count(), 1);
    assert!(text.contains("is not set"));
    assert!(text.contains("already on NuGet"));
}

#[test]
fn package_metadata_is_complete() {
    let project = read("csharp/src/RiceMath.Numconv.csproj");
    for field in [
        "<PackageId>RiceMath.Numconv</PackageId>",
        "<PackageLicenseExpression>MIT OR Apache-2.0</PackageLicenseExpression>",
        "<PackageReadmeFile>README.md</PackageReadmeFile>",
        "<RepositoryUrl>https://github.com/ricemath/ricemath-numconv</RepositoryUrl>",
        "<PackageProjectUrl>https://ricemath.com</PackageProjectUrl>",
        "<GenerateDocumentationFile>true</GenerateDocumentationFile>",
    ] {
        assert!(project.contains(field), "{field}");
    }
    assert!(!project.contains("<PackageReference"));
}

#[test]
fn gate_packs_and_the_readme_names_the_missing_platform() {
    assert!(read("tools/gate.sh").contains("bash csharp/pack-test.sh"));
    let readme = read("csharp/README.md");
    assert!(readme.contains("dotnet add package RiceMath.Numconv"));
    assert!(readme.contains("win-arm64"));
}
