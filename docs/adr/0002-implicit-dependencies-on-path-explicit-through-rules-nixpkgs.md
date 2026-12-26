# Implicit dependencies on PATH, explicit ones through rules_nixpkgs

Bazel and some rule sets assume tools are installed on the system: `test-setup.sh` needs bash, coreutils and findutils, and `preset.update_test` needs gawk, diffutils and sed. These **Implicit dependencies** come from `actionPath` in `tools/nix/bazel-wrapper/flake.nix`, the only PATH actions see. PATH is part of every action's key, so changing it rebuilds every target; `actionPath` therefore holds only implicit dependencies, kept to an absolute minimum. Any tool that one of our own targets needs is declared through rules_nixpkgs instead, so Bazel tracks it and a change rebuilds only that target's dependents.

## Considered Options

- **Add every tool to the flake's PATH.** Simplest, but each addition forces a full rebuild, and Bazel can't see which target needs what.
- **The host's PATH.** Not hermetic, and NixOS has no standard paths to rely on.

## Consequences

A target that depends on a rules_nixpkgs tool needs Nix to build. Declared under `dev_dependency = True`, such tools don't exist for a module that depends on this one, so they belong only in targets that **Downstream projects** never build. How downstream projects consume this repo is still open: `.scratch/consumption-model/issues/01-decide-how-downstream-projects-consume-cpp-template.md`.
