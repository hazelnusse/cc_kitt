# cc_kitt

## Build and test

Run Bazel as `bazelisk` (there is no `bazel` on PATH): `bazelisk test //...` is the green bar. Bazelisk execs `tools/bazel`, which builds a Nix-pinned bazelisk and links `nix.bazelrc`; any shell works, with no `nix develop` first.

- **Lockfile:** `--lockfile_mode=error` is on. After changing `MODULE.bazel`, run `bazelisk mod deps --lockfile_mode=update`.
- **Preset:** `tools/preset.bazelrc` is generated. When `//tools:preset.update_test` goes red, run `bazelisk run //tools:preset.update`.
- **CI:** `.github/workflows/ci.yml` runs `tools/bazel test --config=ci //...` (the job is in `test.yml`, shared with the canary) on every pull request and on pushes to `main`; the required check is the `ci` job. Any `WARNING:` line in that output fails CI unless `tools/ci/allowed_warnings.txt` justifies it (ADR-0005); fix the warning, or add an entry with its reason. Read a failure with `gh run view --log-failed`. Reproduce it locally with the same command: `--config=ci` adds the strict lockfile mode, terse test output, and CI's cache directories under `~/.cache/bazel-ci`, so the first local run fetches the toolchain again.
- **Protecting `main`:** the ruleset, the merge-button settings and the `cachix` environment, which only `main` can use, are code in `tools/nix/github/flake.nix`. The maintainer applies a change to them with `nix run path:tools/nix/github#apply-ruleset`; never run it without their approval. Renaming the `ci` job breaks the required check.
- **Bazel version:** `.bazelversion` pins an exact *stable* release (ADR-0004); a weekly CI canary (`.github/workflows/canary.yml`; start it with `gh workflow run canary`) tests `rolling`, with the lockfile off, since `rolling` may not read the pinned release's lockfile format. A bump is its own change: update the pin, then regenerate the lockfile and preset, and fix or justify any new warning in that same change (ADR-0005).

## NixOS and the toolchain

C++ builds use hermetic-llvm (BCR `llvm`): a static clang with its own runtimes, independent of the host libc. Solve NixOS path problems inside `tools/nix/bazel-wrapper/flake.nix` and the `nix.bazelrc` it generates, the way the current setup does; the toolchain choice and the rejected FHS environment are in `docs/adr/0001-hermetic-llvm-for-hosted-builds.md`.

`actionPath` in that flake is the only PATH that actions and tests see. It holds only the *implicit* dependencies: tools that Bazel itself or a rule set assumes are on the system (`test-setup.sh`, `preset.update_test`), with a comment naming the user of each. Keep it minimal: PATH is part of every action's key, so changing it rebuilds every target (`docs/adr/0002-implicit-dependencies-on-path-explicit-through-rules-nixpkgs.md`).

A tool that a target of ours needs is an explicit dependency: declare it through [rules_nixpkgs](https://github.com/tweag/rules_nixpkgs) and depend on it from that target, so Bazel tracks it and a change rebuilds only its dependents. (rules_nixpkgs isn't in `MODULE.bazel` yet; the first such tool brings it in.)

## Commits and pull requests

The commit is the unit of review, as in Gerrit: one commit per pull request, and its message is the single source of truth.

- **Messages** follow <https://cbea.ms/git-commit/>: a subject of 50 characters or less in the imperative, a blank line, then a body wrapped at 72 that explains why.
- **The PR title and body are the commit's subject and body**, copied verbatim (`gh pr create --fill`). Put anything that doesn't belong in history, such as logs, in a PR comment.
- **Review changes** amend the commit and force-push the branch. Then update the PR title and body if the message changed.
- **Dependent changes** are a stack of single-commit branches (`gh stack`), merged from the bottom up.
- **Merges** are rebase-only, so `main` gets each commit exactly as reviewed.
- **Renovate's pull requests** are the exception: a one-line subject set by `renovate.json`, and Renovate's own pull request body with the release notes and its controls.

## Background

- `docs/adr/`: decisions and why they were made. Read the ADRs covering an area before changing it.
- `docs/notes/`: research and open investigations behind the decisions.
- `docs/archive/`: the superseded Aug 2026 plan, history only.

## Agent skills

### Issue tracker

Issues are local markdown files under `.scratch/<feature>/`. The commit that resolves a ticket also marks it resolved: set its `Status:`, check its criteria, and note any that played out differently. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default triage labels (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`), recorded on a `Status:` line in each issue file. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and one `docs/adr/` at the repo root. See `docs/agents/domain.md`.
