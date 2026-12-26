# Downstream projects consume cc_kitt as a dev dependency

cc_kitt is tooling only: toolchains, build configuration and the test framework that several **Downstream projects** share. A downstream project depends on it with `bazel_dep(name = "cc_kitt", dev_dependency = True)` plus a `git_override` pinned to a semver tag. Bazel drops a module's dev dependencies whenever that module isn't the root, so a **Library consumer** never has cc_kitt, or Nix, in its module graph. Nothing from cc_kitt may appear in a downstream project's shipped targets. Updating is a tag bump, so there are no copies to drift.

- **Toolchains.** cc_kitt depends on `llvm` and registers its toolchains without `dev_dependency`, so they reach a downstream project through its dev dependency. A library consumer brings its own toolchain.
- **Workspace files.** `tools/bazel`, `.bazelversion`, a bazelrc fragment (which includes the preset) and the bazel-wrapper `flake.nix` and `flake.lock` are read before Bazel fetches any module, so cc_kitt generates them into the downstream workspace. They are checked in, marked as generated (a header plus `linguist-generated` in `.gitattributes`), and covered by a drift test. One macro in the downstream project's `BUILD` file creates both the `.update` target and the drift test, and takes any extra implicit dependencies as a parameter (explicit ones go through rules_nixpkgs, ADR-0002). A new project gets its first copy from `nix run github:<owner>/cc_kitt/<tag>#init`, which runs the same generator.
- **Bazel version.** An exact pin in `.bazelversion` replaces `rolling`, and downstream projects follow it in lockstep through the generated file.
- **Releases.** Tags are semver, matching `module(version = ...)`, and stay on 0.x until the model has run in a real project. A minor bump means downstream projects must regenerate or change something.
- **Verification.** cc_kitt uses its own macro as the first downstream project, but as the root module it never exercises the non-root path. `examples/downstream/` (a dev dependency through `local_path_override`) and `examples/library_consumer/` (no Nix, no cc_kitt) are built in CI. They also settle whether a root module's toolchains take priority over a dependency's, which Bazel's docs don't state.

## Considered Options

- **Copying a template** (the original `cpp_template` idea). Copies drift as the tooling evolves, and nothing tells a project it's behind.
- **A git submodule.** It pins the whole repo into the workspace and still needs files at the workspace root.
- **Each downstream project declares `llvm` and registers the toolchain itself.** That's duplicated setup, which is the drift this decision exists to avoid.
- **`tools/bazel` builds the flake straight from GitHub at a pinned revision.** That needs the network before Bazel starts and a second pin to keep in step with `git_override`, and a project can't add its own implicit dependencies.
- **A personal registry, or the Bazel Central Registry.** Real version resolution, but a repo to maintain or a review process to go through, for what is so far only the maintainer's own projects. Revisit if others start using cc_kitt.
- **CMake and Meson shims** for users who don't use Bazel. Dropped.
