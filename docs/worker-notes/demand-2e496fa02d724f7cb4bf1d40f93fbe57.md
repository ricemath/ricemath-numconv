# Worker Notes: demand-2e496fa02d724f7cb4bf1d40f93fbe57

Task: NUMCONV-INSTALL-TEXTS-STAY-TRUE-AFTER-A-RELEASE
Plan:
1. Search for "not on", "not yet on", "not in" with registry names across README.md, docs/, and language folders.
2. Check Cargo.toml version, java/README.md, kotlin/README.md, csharp/*.csproj, and existing gate/page checks.
3. Update install texts to be true before and after publishing, add `<Authors>Kevin J. Rice</Authors>` to C# csproj if needed, and add/update the gate check + tests.
4. Run focused page checks and tests, update CHANGELOG.d/, and commit.
Updated java/README.md, kotlin/README.md, csharp/README.md, python/README.md, wasm/js/README.md, and tools/check_basics.py.
Running parts.py --write and check_basics.py (--self-test and full check).
check_basics.py --self-test passed; check_basics.py passed all checks except pre-existing ungenerated docs/pages/bibliography.md.
Running cargo test --test nuget_workflow --offline and committing.
