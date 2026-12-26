# Decide how downstream projects consume cpp_template

Status: resolved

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

### 2026-12-26: two tiers, and a proposed direction

The maintainer's own C++ projects are the **Downstream projects**, and they may inherit many or all of this repo's development dependencies. A **Library consumer** of one of those projects depends only on its library code, never on the tooling. Avoiding drift as cpp_template evolves is the main concern.

Proposed direction (not yet decided):

1. **A downstream project takes cpp_template with `bazel_dep(..., dev_dependency = True)`.** Bazel drops a module's dev dependencies whenever that module isn't the root, so a library consumer never sees cpp_template, and the boundary is enforced by Bazel rather than by convention. Keeping up to date is a version bump.
2. **cpp_template registers its toolchains as normal (non-dev) dependencies,** so they reach a downstream project through that dev dependency. A library consumer brings its own toolchain.
3. **A downstream project's shipped targets depend on nothing from cpp_template.** The test framework, rules and tools are used only by its tests and tooling.
4. **What can't come through a module dependency is generated, with a drift test.** `tools/bazel`, `.bazeliskrc` and the shared `.bazelrc` flags must be files in the downstream workspace. cpp_template provides targets that write them and a test that goes red when the downstream copy is stale, the pattern `//tools:preset.update` and `preset.update_test` already use here. Copies stay small, and drift becomes a failing test instead of a silent difference.

### 2026-12-26: tooling only, for now

Decided: cpp_template is tooling only. Nothing from it appears in a downstream project's shipped code, so a downstream project can always take it as a dev dependency. If a shared runtime piece turns up later, split it into a separate, Nix-free library module rather than making cpp_template a normal dependency.

### 2026-12-26: resolved

Grilled to a shared understanding and recorded in `docs/adr/0004-downstream-projects-consume-cc-kitt-as-a-dev-dependency.md`. The repo is renamed to **cc_kitt**. The test framework's design, the choice of CI and automatic cc_kitt bumps in downstream projects are left for later.
