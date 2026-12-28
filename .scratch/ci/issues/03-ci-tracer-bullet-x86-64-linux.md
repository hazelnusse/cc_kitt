# 03: CI tracer bullet on `x86_64-linux`

**What to build:** Every push to `main` and every pull request runs the full test suite on GitHub Actions on `x86_64-linux`, and reports one aggregate check whose name stays the same as platforms are added, so a ruleset can require it (ticket 09). This is the first path all the way from a pull request to a green check. Every later CI ticket extends it.

**Blocked by:** None (can start immediately).

**Status:** resolved

- [x] A `ci` workflow triggers on pushes to `main` and on pull requests.
- [x] It runs on `ubuntu-26.04` (an exact label, not `-latest`), installs Nix with `cachix/install-nix-action`, and runs `bazelisk test --config=ci //...` through the repo's wrapper.
  - It calls `tools/bazel` directly, the script developers' `bazelisk` execs, so nothing comes from the runner image's own Bazel tools.
- [x] Its token has `contents: read` only.
- [x] Every action is pinned to a commit SHA with a `# vX.Y.Z` comment.
- [x] A final aggregator job, with `if: always()`, passes only when the test job succeeded, so a skipped or failed job doesn't count as passing.
- [x] The pull request that adds the workflow shows it green.
  - GitHub didn't run the workflow on #3, the pull request that added it: in a repo with no workflow on `main`, it starts none for pull requests. Its first run was the push to `main` when #3 merged, which passed, and every pull request since has run it.
- [x] The project's agent instructions say what CI runs and where to look for results.
