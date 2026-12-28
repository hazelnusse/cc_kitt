# 04: Three-platform matrix

**What to build:** CI proves the build and tests on all three supported host platforms from day 1: `x86_64-linux`, `aarch64-linux` and `aarch64-darwin` (ADR-0003). Platform-specific breakage then shows up when it's introduced, rather than when someone first tries that platform.

**Blocked by:** 02 (portable wrapper), 03 (CI tracer bullet).

**Status:** ready-for-agent

- [ ] The test job is a matrix over `ubuntu-26.04`, `ubuntu-26.04-arm` and `macos-26`, all exact labels, with `fail-fast: false`.
- [ ] On macOS, Nix is the multi-user install (the action's default there).
- [ ] The aggregator from ticket 03 covers every platform in the matrix.
- [ ] All three platforms are green. A platform that can't be made green within this ticket is marked allowed-to-fail, with a new ticket recording what fails and why.
- [ ] This confirms or refutes the spec's "unverified" item about hermetic-llvm on the arm64 Linux and macOS runners.
