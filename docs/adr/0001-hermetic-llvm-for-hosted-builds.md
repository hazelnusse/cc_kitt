# hermetic-llvm for hosted C and C++

Hosted builds use hermetic-llvm (BCR module `llvm`): a fully static clang that compiles glibc stubs, startup files and its runtimes (libc++, libunwind, compiler-rt, sanitizer runtimes) from source. It needs no sysroot, no host libc at build time and no NixOS patches, and it offers a selectable minimum glibc (default 2.28) with working sanitizers. The price is maturity: its options may still change, and a cold build spends about a minute compiling runtimes.

## Considered Options

- **`toolchains_llvm` with a downloaded sysroot.** Worked, but needed a `#!/bin/bash` patch in its wrapper templates and an old Debian sysroot. It is the known-good fallback if hermetic-llvm breaks.
- **`buildFHSEnv` around Bazel.** Rejected 2026-10. Every Bazel run goes through a user namespace that can clash with Bazel's linux-sandbox, and binaries link against the newest nixpkgs glibc, unlike machines without Nix.
- **A Nix-provided toolchain** (`rules_nixpkgs`). Ties every build to Nix; toolchains come from the Bazel Central Registry instead.
- **Static musl.** Sanitizers don't work on musl, and a static libc++ link failed.
- **zig** (`hermetic_cc_toolchain`). It is `zig cc`, not plain clang, with limited sanitizer and coverage support, and a poor fit for bare metal and MC/DC.

Measurements and the full comparison: `docs/notes/hosted-libc-options.md`.

## Consequences

hermetic-llvm is clang-only, so gcc (in scope, see ADR-0003) needs a second toolchain.
