# First release

This document gives the steps of the owner for the first release, one registry at a time.
The factory does not publish, push or tag. The owner does these steps.
The crate and the packages have version `0.0.0` and the crate has `publish = false`. Before the
first release, the owner sets the real version and removes `publish = false`.

| Registry | Tag | Workflow | GitHub environment |
| --- | --- | --- | --- |
| crates.io | `v<version>` | `release.yml` | `crates-io` |
| npm | `npm-v<version>` | `npm.yml` | `npm` |
| CPAN | `perl-v<version>` | `cpan.yml` | `cpan` |
| Go | `v<version>` | none (the Go proxy reads the tag) | none |

A manual start of a workflow (workflow_dispatch) is a dry run. It publishes nothing.

## 1. crates.io

1. Make the crate `ricemath-numconv` on crates.io with a first upload by the owner, or reserve the name.
2. In the crate settings on crates.io, add a trusted publisher: repository `ricemath/ricemath-numconv`, workflow `release.yml`, environment `crates-io`.
3. Make the GitHub environment `crates-io`. Add no secret.
4. Set the version in `Cargo.toml` and run `tools/gate.sh`. It must end with `GATE GREEN`.
5. Start `release` by hand. The `check` job must pass.
6. Push the tag `v<version>`. The tag must equal `v` plus the version of `Cargo.toml`.
7. Check: `curl -s https://index.crates.io/ri/ce/ricemath-numconv` shows the line with `"vers":"<version>"`, and `cargo add ricemath-numconv@<version>` works in a new project.

## 2. npm

1. In the npm settings of the package `@ricemath/numconv`, add a trusted publisher: repository `ricemath/ricemath-numconv`, workflow `npm.yml`, environment `npm`. Make the scope `@ricemath` first.
2. Make the GitHub environment `npm`. Add no secret.
3. Set the version in `wasm/js/package.json`.
4. Start `npm` by hand. It builds, tests and runs `npm publish --dry-run`.
5. Push the tag `npm-v<version>`. The tag must equal `npm-v` plus the version of `wasm/js/package.json`.
6. Check: `npm view @ricemath/numconv@<version> version` prints the version. In a new folder, run `npm install @ricemath/numconv` and load the package.

## 3. CPAN

1. Make a PAUSE account that can upload `Math::RiceMath::Numconv`.
2. Make the GitHub environment `cpan`. CPAN has no trusted publishing: the workflow reads `PAUSE_USER` and `PAUSE_PASSWORD` from the secrets of this environment. This is the same form as the library ricemath-conv. Keep the secrets in the environment only.
3. Set the version in `perl/lib/Math/RiceMath/Numconv.pm`.
4. Start `CPAN` by hand. It builds and tests the distribution and uploads nothing.
5. Push the tag `perl-v<version>`. The version of the distribution must equal the tag.
6. Check: `https://metacpan.org/release/Math-RiceMath-Numconv` lists the version (the index can need some minutes), and `cpanm Math::RiceMath::Numconv` installs it.

## 4. Go

1. Make `ricemath.com/numconv` resolve to the repository (the `go-import` meta tag of `ricemath.com`). The module is in the sub-folder `go/`, so its tag is `go/v<version>`.
2. Run `tools/gate.sh`. The Go steps must pass.
3. Push the tag `go/v<version>`.
4. Check: `GOPROXY=https://proxy.golang.org go list -m ricemath.com/numconv@v<version>` prints the module, and `https://pkg.go.dev/ricemath.com/numconv` shows the licence.

Note: the two names `v<version>` (crates.io) and `go/v<version>` (Go) are different tags.
