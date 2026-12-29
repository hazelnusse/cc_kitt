# 07: Cachix for the Nix store

**What to build:** CI reads Nix store paths from, and pushes them to, the public Cachix cache `hazelnusse`, the same way `infra` does. Runs without the token, such as pull requests from forks, still read from it.

**Blocked by:** 04 (three-platform matrix). **Human prerequisite:** the maintainer sets the `CACHIX_AUTH_TOKEN` repository secret.

**Status:** resolved

- [x] `cachix/cachix-action` (SHA-pinned) runs after the Nix install on every platform, using the `hazelnusse` cache.
- [x] A run on `main` pushes this repo's own store paths, and skips paths already on cache.nixos.org.
  - Only pushes to `main` get the token. `infra` reads from the same cache, and Nix trusts the cache's signature rather than what a path contains, so a pull request's code must never hold the token. `skipPush` wouldn't be enough, since the action leaves the token where later steps can read it. The canary gets no token either.
  - The first upload happens on the push to `main` after this merges.
- [x] A run without the secret still succeeds, read-only.
  - That now means every pull request, starting with the one for this ticket.
- [x] The workflow's token permissions stay `contents: read`.
