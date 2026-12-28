# 03: CI tracer bullet on `x86_64-linux`

**What to build:** Every push to `main` and every pull request runs the full test suite on GitHub Actions on `x86_64-linux`, and reports one aggregate check whose name stays the same as platforms are added, so a ruleset can require it (ticket 09). This is the first path all the way from a pull request to a green check. Every later CI ticket extends it.

**Blocked by:** None (can start immediately).

**Status:** ready-for-agent

- [ ] A `ci` workflow triggers on pushes to `main` and on pull requests.
- [ ] It runs on `ubuntu-26.04` (an exact label, not `-latest`), installs Nix with `cachix/install-nix-action`, and runs `bazelisk test --config=ci //...` through the repo's wrapper.
- [ ] Its token has `contents: read` only.
- [ ] Every action is pinned to a commit SHA with a `# vX.Y.Z` comment.
- [ ] A final aggregator job, with `if: always()`, passes only when the test job succeeded, so a skipped or failed job doesn't count as passing.
- [ ] The pull request that adds the workflow shows it green.
- [ ] The project's agent instructions say what CI runs and where to look for results.
