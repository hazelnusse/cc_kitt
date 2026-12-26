# Decide how downstream projects consume cpp_template

Status: needs-triage

## Question

This repo holds C++ tooling and infrastructure that several **Downstream projects** should share instead of duplicating (see `GLOSSARY.md`). How does a downstream project get it? Copying is ruled out because copies drift; a Bazel module dependency (`bazel_dep`, from the BCR or a git/archive override) is the likely mechanism.

## What is settled

- Developers, here and in downstream projects, need Nix installed but work through `bazelisk`, which reaches Nix through `tools/bazel`; they don't run `nix` themselves.
- CI installs Nix and runs the same way developers do.
- Tools provided through rules_nixpkgs go only in targets that downstream projects never build (ADR-0002).
- CMake and Meson shims for non-Bazel users may be dropped entirely.

## Open questions

- **Toolchain.** `MODULE.bazel` declares `llvm` and `register_toolchains` with `dev_dependency = True`, so a module depending on this one gets no toolchain today. Should cpp_template register it for downstream projects, or should each downstream project register it?
- **`tools/bazel`.** Bazelisk runs `tools/bazel` from the workspace root, so each downstream project needs one. How is it shared without copying it?
- **Bazel flags.** `.bazelrc` and the generated `tools/preset.bazelrc` live in this repo. How do downstream projects get the same flags?
- **Test framework.** If downstream projects write their tests with it, it is a shipped target and must build without Nix; only its self-tests are dev-only.
- **Nix boundary.** Does anything a downstream project ships require Nix for *its* users?
- **Name.** "cpp_template" suggests a repo to copy, which is the model being ruled out.

## Comments
