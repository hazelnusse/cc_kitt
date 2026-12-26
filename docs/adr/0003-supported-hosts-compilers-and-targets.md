# Supported hosts, compilers and targets

Hosted builds target Linux and macOS on x86_64 and aarch64, with clang and gcc. Bare-metal Cortex-M, Cortex-R and RISC-V are in scope too, with their tests run under QEMU in CI, not just compiled. Windows and MSVC are out of scope: no Windows platform, no MSVC toolchain, no Windows-specific code paths.

## Consequences

- hermetic-llvm (ADR-0001) is clang-only, so gcc needs a second toolchain.
- Code that must also run on bare metal works without exceptions and, ideally, without the heap. This binds the in-house test framework (`docs/notes/bare-metal-single-toolchain.md`).
