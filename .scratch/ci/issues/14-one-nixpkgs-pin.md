# 14: Pin nixpkgs once for all of cc_kitt's Nix tooling

**What to build:** cc_kitt's Nix tooling, the Bazel wrapper and the GitHub settings, comes from a single flake with a single lock, so nixpkgs is pinned in exactly one place. A nixpkgs bump is then one lock change in one Renovate pull request, and it's evident that every tool uses the same nixpkgs. Today the two tools are separate flakes, each locking its own nixpkgs, and only a `renovate.json` group rule keeps them in step. Nix can't share one lock between independent flakes. A root flake that the others `follows` doesn't help, because each flake's lock still records the whole input tree.

**Blocked by:** None (can start immediately).

**Status:** resolved

- [x] One flake provides both the Bazel wrapper and `apply-ruleset`, with one lock file. No other `flake.lock` remains in the repo.
  - `tools/nix/flake.nix`, with outputs `bazel-wrapper` and `apply-ruleset`, and `tools/nix/flake.lock`.
- [x] `tools/bazel` builds the wrapper from that flake, and its cache key covers that flake's `flake.nix` and `flake.lock`. Editing only the GitHub settings may rerun its `nix build`, but doesn't change the wrapper's derivation or `actionPath`, so no Bazel action is invalidated.
  - The wrapper's derivation is the same before and after (`7dp6sk4…-bazel-wrapper.drv`), and it builds the store path that `main`'s CI pushed to Cachix.
- [x] `apply-ruleset` produces exactly the same ruleset, merge-button settings and `cachix` environment as before: the request bodies it sends are byte-identical.
  - All three request bodies are the same store paths as before.
- [x] AGENTS.md, the flake's header comment, and anything else naming the old paths point at the new flake.
- [x] `renovate.json` drops the `nixpkgs` group rule, and Renovate's lock maintenance updates the single lock.
- [x] CI is green on all three platforms, with no new warnings.
  - Locally, `bazelisk test --config=ci //...` passes with no warnings. Found along the way: since #25's nixpkgs, x86_64-darwin no longer evaluates (nixpkgs 26.11 dropped it), though ADR-0003 targets it. That's outside this ticket, and the system list is unchanged.
