# 07: Cachix for the Nix store

**What to build:** CI reads Nix store paths from, and pushes them to, the public Cachix cache `hazelnusse`, the same way `infra` does. Runs without the token, such as pull requests from forks, still read from it.

**Blocked by:** 04 (three-platform matrix). **Human prerequisite:** the maintainer sets the `CACHIX_AUTH_TOKEN` repository secret.

**Status:** ready-for-agent

- [ ] `cachix/cachix-action` (SHA-pinned) runs after the Nix install on every platform, using the `hazelnusse` cache.
- [ ] A run on `main` pushes this repo's own store paths, and skips paths already on cache.nixos.org.
- [ ] A run without the secret still succeeds, read-only.
- [ ] The workflow's token permissions stay `contents: read`.
