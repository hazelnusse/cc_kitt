# 10: Renovate config

**What to build:** The repo declares what Renovate keeps current, ready for the self-hosted Renovate in ticket 12 (ADR-0006): the pinned Bazel version, the module dependencies and their lockfile, the workflow actions by SHA, and the Nix flake's inputs.

**Blocked by:** None (can start immediately).

**Status:** ready-for-agent

- [ ] A Renovate config turns on the `bazelisk` and `bazel-module` managers, the `github-actions` manager with SHA digest pinning, and the beta `nix` manager, which needs opting into.
- [ ] Bazel version updates are limited to stable releases.
- [ ] The preset-update command that bot pull requests need is named in the config, so the librem setup can allow exactly that command and no others.
- [ ] Renovate's config validator passes on it.
