# Spec: CI for cc_kitt, day 1

Grilled 2026-12-27. Decisions with lasting weight are in ADR-0004 (as updated), ADR-0005 and ADR-0006. This spec holds the mechanics, which are easy to change later. Tickets: `issues/01` to `issues/12`. The downstream Renovate preset isn't among them: it ships with the ADR-0004 work, because what it ignores depends on the generated workspace files.

## Platform

- GitHub Actions, with the repo public (it is, since 2026-12-27), so standard runners cost nothing, macOS included.
- Workflows live in `.github/workflows/`. Forgejo reads that directory when `.forgejo/workflows/` is absent, so a later move needs only small changes.

## The `ci` workflow

- **Triggers:** pushes to `main`, and pull requests.
- **Permissions:** `contents: read`, and nothing else.
- **Actions** are pinned to commit SHAs with a `# vX.Y.Z` comment; Renovate updates them.
- **Matrix** (`fail-fast: false`), with exact runner labels and no `-latest`:

  | System | Runner |
  |---|---|
  | `x86_64-linux` | `ubuntu-26.04` |
  | `aarch64-linux` | `ubuntu-26.04-arm` |
  | `aarch64-darwin` | `macos-26` |

  Pull requests run only the two Linux systems. GitHub often has no `macos-26` runner free and cancels the job after 15 minutes, which happened to three of the first seven macOS jobs (another waited five hours), so a required macOS job would block merges on runner capacity. macOS runs on every push to `main` and in the weekly canary, so a macOS-only break shows up right after it merges.

- **Steps:**
  1. Check out the repo.
  2. Install Nix with `cachix/install-nix-action`. On macOS this is the multi-user install, which is the action's default there.
  3. Turn on Cachix with `cachix/cachix-action`, using the public cache `hazelnusse` and `CACHIX_AUTH_TOKEN` as a repo secret. Runs without the secret, such as pull requests from forks, only read from it.
  4. Restore Bazel's disk cache and repository cache with `actions/cache` (see Caching).
  5. Run `bazelisk test --config=ci //...` and save its output.
  6. Run the warnings check on that output (see Warnings).
- **Aggregator:** a final job that needs the matrix, runs with `if: always()`, and passes only if the matrix succeeded. It's the one required check, and its name stays the same as platforms are added (`infra`'s pattern).

## Caching

- **Nix store:** Cachix, as above. It pushes only paths that aren't already on cache.nixos.org.
- **Bazel:** `actions/cache` for the disk cache and the repository cache.
  - Key: OS, architecture, and a hash of `MODULE.bazel.lock` plus `.bazelversion`.
  - Only `main` saves; pull requests restore `main`'s cache.
  - Cap the disk cache at about 3 GB per platform, so three platforms stay under GitHub's 10 GB per repo.
- A remote cache (BuildBuddy, for example) is a possible later addition if cold builds get slow.

## Warnings (ADR-0005)

- A script in cc_kitt reads the saved Bazel output. It fails on any `WARNING:` line that doesn't match an entry in `tools/ci/allowed_warnings.txt`.
- Each allowlist entry is a regex plus a required justification comment. The file starts empty.
- Downstream projects run the same script, against their own allowlist.

## Canary

- A separate workflow, run weekly and by `workflow_dispatch`, does the same matrix and steps with `USE_BAZEL_VERSION=rolling`.
- It's never a required check. Its results are watched in the Actions tab.

## Protecting `main`

The ruleset is kept as code in cc_kitt, following `infra`'s `github-ruleset.nix`:

- the aggregator check required, with `strict` up-to-date checks
- changes only through pull requests, with 0 approvals required
- linear history, with rebase merges only, so each reviewed commit lands as written
- deletion and force pushes blocked
- no bypass actors

## Prerequisites in cc_kitt

1. **Make `tools/bazel` portable to macOS.** Replace `mv -T`, which BSD `mv` lacks, with an atomic rename that works on both systems. `sha1sum` is fine, since macOS 15 and later has it.
2. **Pin stable Bazel 9.4.0** in `.bazelversion` and regenerate `MODULE.bazel.lock`. Already verified: it builds, passes, and produces the same preset. Keep the two preset overrides, since the warnings return with 10.0.0 (upstream bazelrc-preset.bzl #123, #124).
3. **Update `AGENTS.md`'s "Bazel version" line** to say stable releases, with the canary covering `rolling`.

## Renovate (ADR-0006)

- **In cc_kitt:** a `renovate.json` with these managers:
  - `bazelisk`
  - `bazel-module`, including `MODULE.bazel.lock`
  - `github-actions`, with `helpers:pinGitHubActionDigests`
  - `nix`, opted in
- **In cc_kitt, for downstream projects:** a Renovate preset that bumps the cc_kitt `git_override` commit and ignores the generated **Workspace files**.
- **In `infra`** (separate repo, separate ticket):
  - a `librem-renovate.nix` using `services.renovate`, with `nix`, `bazelisk` and `git` as `runtimePackages` and a daily timer
  - `allowedUnsafeExecutions = [ "bazelModDeps" ]`, and `allowedCommands` limited to the preset update
  - a wrapper that mints the installation token with `gh-token` before Renovate starts
  - the App's private key in sops
- **By hand, in GitHub's web UI:** register the GitHub App, with the permissions in Renovate's GitHub platform docs, and install it on `cc_kitt` only.

## Not on day 1

- The `examples/downstream/` and `examples/library_consumer/` workspaces from ADR-0004. They join the CI matrix when they exist.
- `-Werror` in the toolchain (ADR-0005), when there's real code to compile.
- Linux on other architectures. (macOS on x86_64 is out of scope: ADR-0003.)
- Testing library consumers against other Bazel versions or compilers. That's each downstream project's decision.

## Unverified

- That Renovate's `bazel-module` manager updates `git_override` commits.
- The whole path from Renovate on librem, through a GitHub App token, to a bot pull request with regenerated files and green CI.

## Verified

- hermetic-llvm on `macos-26` and `ubuntu-26.04-arm` runners: the test suite passes on both with no warnings, and the lockfile holds in `error` mode on every host (ticket 04, PR #10).
