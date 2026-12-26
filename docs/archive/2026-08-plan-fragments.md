# Original cpp_template plan (Aug 2026) — recovered fragments

The full plan (~294 lines, `~/.claude/plans/i-d-like-to-create-iterative-starlight.md`)
was deleted by Claude Code's 30-day transcript/plan cleanup along with the planning
session itself. What survives:

1. **Memory summary** (written 2026-08-24): Bazel-first, Nix-assisted dev experience
   vs. CMake/Meson consumer shims needing no Bazel/Nix; clang/gcc hosted plus bare-metal
   Cortex-M/Cortex-R/RISC-V under QEMU; sanitizers; in-house macro-free test framework
   (chosen over doctest/ut/skytest); MC/DC coverage (Clang 18+/GCC 14+); Doxygen to
   gh-pages; toolchains BCR-sourced, not Nix-provided; `bazel-to-cmake` rejected.
   The *reasons* behind those choices were in the lost file.
2. **Overrides since** (2026-10-24): no `buildFHSEnv` (host has nix-ld); minimal flake
   (bazelisk only); no plain-Bazel/Bazelisk-only fallback.
3. **The lines below**, from a 2026-10-24 `grep -n -A3 'nix|tools/bazel|wrapper'` over
   the plan, so they skew toward Nix/toolchain topics. Numbers are original line numbers;
   `:` = matched line, `-` = context; `--` = gap.

Note the fragment says Windows/MSVC were dropped from scope, newer than the memory summary.

```text
10:- Nix should manage the *development* environment only — never a consumer dependency.
11-- "Development dependencies" (linters, static analysis, formatters, test framework internals) must be structurally separated from "usage dependencies" (C++ standard, third-party libs the shipped code actually needs).
12-- Sanitizers (asan/tsan/ubsan/rtsan) must be wired into the build.
13-- **Toolchains: clang/LLVM and gcc only. Hosts: Linux and macOS (x86_64/aarch64) only.** Windows and MSVC were explicitly dropped from scope — no Windows platform, no MSVC toolchain, no Windows-specific backends anywhere. Bare-metal ARM Cortex-M, Cortex-R, and RISC-V (no OS) are in scope, with QEMU execution of bare-metal tests in CI, not just compile-only.
--
25:├── flake.nix / flake.lock             # dev environment ONLY — see below
26-├── .clang-format / .clang-tidy
27-├── LICENSE                            # TODO: user to choose — left as placeholder
28-├── README.md / CONTRIBUTING.md / CHANGELOG.md
--
38:│   ├── local/BUILD.bazel              # opt-in only: nixpkgs_cc_configure_hermetic-based cc_toolchain, unregistered by default
39-│   └── cross/{cortex_m,cortex_r,riscv}/   # per-board: linker scripts + startup code, via cc_include_linker_script
40-│
41-├── rules/                             # custom Bazel rules (.bzl), pattern borrowed from oliverlee/cortex_m
--
65:│   ├── bazel                           # self-bootstrapping wrapper (Bazel/Bazelisk's tools/bazel convention):
66:│   │                                   #   Nix FHS env so BCR-downloaded prebuilt toolchains work on NixOS
67:│   ├── bazel-wrapper/                  # Nix derivation sources hashed/cached by tools/bazel
68-│   ├── version_drift/                  # scheduled checker: Bazel rolling, GCC/LLVM/ATfE releases, C++ standard window
69-│   ├── BUILD.bazel                     # test_all_platforms: rules_multirun aggregator over platforms/ list
70-│   └── coverage/{BUILD.bazel,report.sh}   # combined lcov -> genhtml/llvm-cov show HTML report
--
110:- **`MODULE.bazel`**: two clearly-banked `bazel_dep` sections — usage deps at top and `dev_dependency = True` deps below (`toolchains_llvm`, `toolchains_arm_gnu`, `toolchains_riscv_gnu`, `rules_nixpkgs_core`, `rules_multirun`, `rules_python` for `//docs:serve`/`tools/version_drift`, buildifier, etc.) — with a lint check enforcing the ordering/banner.
111-- **`platforms/`**: `platform()` targets for each hosted OS/arch combo (`platforms/hosted/`) plus bare-metal `cortex_m` / `cortex_r` / `riscv32` platforms (`platforms/bare_metal/`) built on `@platforms//cpu` and a freestanding-OS constraint. The canonical list of "all platforms we test" lives as a single Starlark constant in the top-level `platforms/BUILD.bazel`, consumed by both CI and the local test-all aggregator — new platforms are added in exactly this one place.
112-
113-### Toolchain sourcing — default vs. opt-in local
--
115:Modeled on the validated pattern in `oliverlee/cortex_m` (a real Bazel+Nix+QEMU Cortex-M repo), toolchains are **Bazel-native by default, not Nix-provided**:
116-
117-- **Default toolchains** (registered via `register_toolchains()` in `MODULE.bazel`, active with zero flags): `toolchains_llvm` (clang, hosted), `toolchains_arm_gnu` (`arm-none-eabi-gcc`, Cortex-M and Cortex-R via `-mcpu`), **Arm Toolchain for Embedded** (clang/LLVM for the same Cortex-M/Cortex-R targets — see below), `toolchains_riscv_gnu` (RISC-V GNU — a lower-activity community BCR module, worth a maintenance check before relying on it). Hosted **gcc** (Linux/macOS) is *explicitly version-selected*: specific `gcc-<N>` packages are installed per the Compiler Support Policy (`apt install gcc-<N>` on Linux runners, Homebrew on macOS), then picked up by Bazel's built-in autoconfigured system toolchain — there's no widely-used hermetic BCR module for hosted gcc the way `toolchains_llvm` exists for clang. Everything except hosted gcc is fetched by Bazel itself as prebuilt archives, so CI for hosted clang and all bare-metal targets needs only Bazelisk.
118:- **Opt-in "local" toolchain**: `toolchains/local/` defines a `cc_toolchain` from `rules_nixpkgs_core`'s `nixpkgs_cc_configure_hermetic` (the hermetic variant — plain `nixpkgs_cc_configure` leaks host env vars into autodetection). It's **not** registered via `register_toolchains()`; it's reached via `build:local-toolchain --extra_toolchains=//toolchains/local:nix_cc_toolchain` in `.bazelrc`, so trying it is just `bazel test --config=local-toolchain //...`.
119-- **`toolchains/cross/{cortex_m,cortex_r,riscv}/`**: per-board linker scripts and startup code, attached via `rules/cc_include_linker_script.bzl` (a `CcInfo`/linking-context provider, no manual `-L`/`-T` flags). Startup code may need small toolchain-conditional variants between the gcc path (newlib/newlib-nano) and the ATfE path (picolibc).
120-
121-### Arm Toolchain for Embedded (ATfE) — bare-metal clang
--
181:## `flake.nix` — narrowed role
182-
183:Following `oliverlee/cortex_m`'s pattern, Nix's job is small since toolchains are Bazel-native by default:
184-
185:1. **Self-bootstrapping `tools/bazel` wrapper**: Bazel/Bazelisk exec into `tools/bazel` if present. It hashes `tools/bazel-wrapper/`, builds/caches a Nix FHS environment (`bash`, `bazelisk`, `coreutils`), and on NixOS generates an auto-imported `.bazelrc` snippet working around non-standard paths that BCR-downloaded prebuilt toolchains assume. Plain `bazel test //...` then works from any shell, including NixOS, with no `nix develop` first.
186:2. **The opt-in local-toolchain path** (`toolchains/local/`, via `rules_nixpkgs_core`): Nix packages are only pulled when `--config=local-toolchain` is used.
187:3. **A conventional `devShells.default`** for editor/IDE convenience and non-Bazel tools (clang-format/clang-tidy, cppcheck/include-what-you-use, lcov/gcovr, doxygen, QEMU for manual runs) — a convenience layer, not what CI or `tools/bazel` depend on.
188-
189:The flake carries an explicit top-comment boundary statement (mirrored in `README.md`/`docs/dev-vs-consumer.md`): Nix supports *developing* the template only; a downstream Bazel consumer never needs Nix, and hosted CI needs only Bazelisk.
190-
191-## In-House Test Framework (`testing/`)
192-
--
261:1. From a clean shell with only Bazelisk on `PATH`, `bazel test --config=ci --config=linux_x86_64 --config=clang //lib/... //app/... //testing/...` succeeds using the exact rolling version in `.bazelversion`. Separately, `nix develop` succeeds and `which clang-format qemu-system-arm qemu-system-riscv32 buildifier doxygen` resolve.
262-2. The same command passes, including a framework self-test that deliberately fails an `expect()` and asserts the sink captured it.
263-3. The same command passes with `--config=cxx23` and with `--config=cxx26` on the newest-supported clang and gcc.
264-4. Each sanitizer config (`asan`/`tsan`/`ubsan`/`rtsan`) runs clean on a hosted platform; `rtsan` under `gcc` fails with a clear error rather than silently no-op'ing.
--
276:- **Rolling Bazel vs. BCR module compatibility**: rolling releases can flip incompatible flags or change C++ rules (`rules_cc` migration) before `toolchains_llvm`, `toolchains_arm_gnu`, `toolchains_riscv_gnu`, `rules_nixpkgs_core`, or `rules_multirun` catch up. Bump PRs may stall waiting on upstream fixes; the `last_green` canary gives early warning. Confirm at implementation time that every dev-dep module works on the then-current rolling release.
277-- **C++26 coverage on oldest-supported compilers**: the N−3 window's oldest GCC/Clang may only partially implement C++26 (and bare-metal GNU toolchains lag further), which is why CI limits `cxx26` to newest compilers. Revisit as the windows slide.
278-- **C++23 library support on cross toolchains**: verify `std::expected`, `std::source_location`, etc. are available in the newlib/picolibc-based bare-metal toolchains; C++20 is no longer a fallback.
279-- QEMU machine models are decided, but confirm the pinned QEMU version ships `mps3-an536` and `mps3-an524`.
--
290:- `rules_nixpkgs_core` toolchains aren't compatible with remote execution — irrelevant today.
291:- The Nix-bootstrapped `tools/bazel` wrapper adds complexity for a NixOS-specific benefit; decide whether to ship it by default or as an optional recipe.
292-- Bare-metal coverage is out of scope for v1; MC/DC inherits the exclusion.
293-- `gh-pages` deployment action choice and `contents: write` scoping are implementation details for `ci-pages.yml`.
294-- `docs/doxygen-awesome-css/` vendoring mechanism is an implementation-time choice.
--
```
