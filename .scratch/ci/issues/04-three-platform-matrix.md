# 04: Three-platform matrix

**What to build:** CI proves the build and tests on all three supported host platforms from day 1: `x86_64-linux`, `aarch64-linux` and `aarch64-darwin` (ADR-0003). Platform-specific breakage then shows up when it's introduced, rather than when someone first tries that platform.

**Blocked by:** 02 (portable wrapper), 03 (CI tracer bullet).

**Status:** resolved

- [x] The test job is a matrix over `ubuntu-26.04`, `ubuntu-26.04-arm` and `macos-26`, all exact labels, with `fail-fast: false`.
  - macOS runs on pushes to `main`, not on pull requests: GitHub often had no `macos-26` runner free, and cancelled three of the first seven macOS jobs. See the spec's Matrix section.
- [x] On macOS, Nix is the multi-user install (the action's default there).
- [x] The aggregator from ticket 03 covers every platform in the matrix.
- [x] All three platforms are green. A platform that can't be made green within this ticket is marked allowed-to-fail, with a new ticket recording what fails and why.
- [x] This confirms or refutes the spec's "unverified" item about hermetic-llvm on the arm64 Linux and macOS runners.
