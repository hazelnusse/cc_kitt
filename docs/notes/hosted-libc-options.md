# Hosted Linux: where libc comes from (options considered)

*Written 2026-12-25. Decision: **hermetic-llvm** (BCR module `llvm`, 0.8.28), recorded in
[ADR-0001](../adr/0001-hermetic-llvm-for-hosted-builds.md). Measurements are from a NixOS x86_64 host with nix-ld; versions will drift.*

## The problem

NixOS has no `/usr/lib`, `/lib64/ld-linux-x86-64.so.2` (unless nix-ld is enabled),
or `/bin/bash`. A C++ toolchain on Linux needs a libc in two separate roles:

- **When building:** headers, startup files (`crt1.o`, `crti.o`, ...) and `libc.so`/`libm.so`
  for the linker to link against.
- **When running:** the dynamic loader and the real `libc.so.6` when the test executes.

The compiler binary itself may also need a libc to run, which is a third role that's
easy to miss: the prebuilt LLVM used by `toolchains_llvm` needs glibc 2.34+,
libstdc++, libz and libgcc_s.

## Key facts

- **The glibc version you build against is the minimum the binary needs, not the
  version it runs with.** At run time the binary uses the host's glibc. glibc is
  backward compatible, so building against 2.28 runs on 2.28+. Building against
  2.44 runs only on 2.44+. Older is more portable, but newer functions are missing
  (e.g. `strlcpy` needs 2.38).
- nix-ld makes `/lib64/ld-linux-x86-64.so.2` point to a shim that loads the
  NixOS glibc (2.44 at the time). That is what made prebuilt binaries run.

## Options

| Option | Build-time libc | Run-time libc | Compiler needs nix-ld? | Notes |
|---|---|---|---|---|
| **A. `toolchains_llvm` + downloaded sysroot** | Chromium Debian sysroot (stretch, glibc 2.24) | Host glibc via nix-ld | Yes | Worked. Needed a patch changing `#!/bin/bash` to `#!/usr/bin/env bash` in three `.tpl` wrapper templates. The sysroot is old; a newer one is Debian bullseye (2.31). Its libstdc++ is too old if you switch from libc++. ~50 lines of `MODULE.bazel`. |
| **B. `buildFHSEnv` around Bazel** | nixpkgs glibc in the FHS namespace | Same | No (FHS provides libs) | No sysroot and no bash patch. But every Bazel run goes through a user namespace, which can clash with Bazel's linux-sandbox. Binaries link against the newest nixpkgs glibc, so they need it at run time, which differs from non-Nix CI. Mostly duplicates nix-ld. Rejected 2026-10. |
| **C. Nix-provided toolchain** (`rules_nixpkgs`, `nixpkgs_cc_configure_hermetic`) | Nix glibc | Nix glibc via `/nix/store` paths | No | Native on NixOS. Ties development to Nix and contradicts "toolchains come from the Bazel Central Registry". The original plan kept it only as an opt-in `--config=local-toolchain`. |
| **D. musl, static** | musl | None (self-contained) | Depends on toolchain | Tests stop depending on the host libc. **Sanitizers basically don't work on musl.** With hermetic-llvm, a musl `cc_test` failed to link (shared `libc++.so.1` in a static link); not pursued further. |
| **E. zig** (`hermetic_cc_toolchain` 4.3.0) | glibc stubs built by zig, version selectable (e.g. `x86_64-linux-gnu.2.28`) | Host glibc | No | Easy cross-compiling, no sysroot. But it's `zig cc`, not plain clang. Sanitizer and coverage support is limited, and it doesn't fit the bare-metal and MC/DC goals. |
| **F. hermetic-llvm** (BCR `llvm`, formerly `toolchains_llvm_bootstrapped`) — **chosen** | glibc headers + generated **stubs** (symbols only) + startup files compiled from glibc sources; selectable 2.17–2.44, default 2.28 | Host glibc via nix-ld | **No** (clang is fully static) | No sysroot, no patch, 2-line `MODULE.bazel`. libc++, libunwind, compiler-rt and sanitizer runtimes are built from source per target. Less mature: the README warns options (sanitizers, PIE, link modes) may change. |

`toolchains_llvm` 1.15 also has an opt-in "hermetic LLVM" distribution from the same
project. It changes how the compiler is packaged, but not the sysroot question.

## What was verified with hermetic-llvm (2026-12-25)

- `bazel test //...` (smoke test + preset test) passed with no extra configuration.
- `env -i clang --version` works, so the compiler has no host dependencies.
- The test binary still loads `/lib64/ld-linux-x86-64.so.2` and needs `libc.so.6`
  and `libm.so.6`, plus `libc++.so.1`, `libc++abi.so.1` and `libunwind.so.1` from
  Bazel's runfiles. So running tests on NixOS still needs nix-ld; that is normal
  for dynamically linked Linux binaries.
- `--@llvm//config:asan=True`: the smoke test passed and a deliberate heap overflow
  was reported as `heap-buffer-overflow`. Other sanitizer flags exist in
  `@llvm//config` (ubsan, msan, tsan, lsan, rtsan, tysan, nsan, dfsan).
- `--platforms=@llvm//platforms:linux_x86_64_gnu.2.44` built and passed.
- `--platforms=@llvm//platforms:linux_aarch64` cross-compiled an AArch64 binary
  (it was not run; that needs QEMU user mode or real hardware).
- Cost: a cold build runs ~720 actions (~1 min) to build runtimes from source; the
  first ASan build ran ~2,700. After that the cache makes rebuilds near-instant.

## When to revisit

- hermetic-llvm breaks on a Bazel `rolling` bump or an `llvm` module upgrade:
  option A is the known-good fallback.
- You need test binaries that don't depend on the host libc at all: revisit D
  (musl) for non-sanitizer configs, and debug the static libc++ link.
- You want gcc as a second hosted compiler: hermetic-llvm is clang-only. Its
  libstdc++ support (`@llvm//constraints/cxxstdlib:libstdcxx.<ver>`) is still
  clang, so real gcc needs another toolchain.
- Bare metal: see [bare-metal-single-toolchain.md](bare-metal-single-toolchain.md).
