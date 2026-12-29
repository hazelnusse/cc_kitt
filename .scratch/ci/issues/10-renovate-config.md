# 10: Renovate config

**What to build:** The repo declares what Renovate keeps current, ready for the self-hosted Renovate in ticket 12 (ADR-0006): the pinned Bazel version, the module dependencies and their lockfile, the workflow actions by SHA, and the Nix flake's inputs.

**Blocked by:** None (can start immediately).

**Status:** resolved

- [x] A Renovate config turns on the `bazelisk` and `bazel-module` managers, the `github-actions` manager with SHA digest pinning, and the beta `nix` manager, which needs opting into.
  - `nix` also needs lock file maintenance. Our flakes follow `nixos-unstable`, and for an input that follows a branch, the manager only refreshes `flake.lock` through lock file maintenance. A local dry run found no nixpkgs update without it, even though the branch had moved on.
- [x] Bazel version updates are limited to stable releases.
- [x] The preset-update command that bot pull requests need is named in the config, so the librem setup can allow exactly that command and no others.
  - That command is `bazelisk run //tools:preset.update`, run after a Bazel or `bazelrc-preset.bzl` bump. The lockfile isn't a command: Renovate regenerates it itself once librem allows `bazelModDeps`.
- [x] Renovate's config validator passes on it.
  - The validator from nixpkgs' Renovate 45.39.3 passes in `--strict` mode. A local `--platform=local --dry-run=lookup` run matched every manager to its files (both flakes included) and reported no problems.
  - Commit subjects are set to `Update <name> to <version>`. Renovate's pull request bodies stay its own, as AGENTS.md now says.
  - Left for ticket 12's first real run: the rendered subjects, whether the lockfile and preset are regenerated, and whether `flake.lock` files in subdirectories get updated.
