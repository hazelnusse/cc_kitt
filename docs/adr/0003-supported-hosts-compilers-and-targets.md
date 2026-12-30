# Supported hosts, compilers and targets

Hosted builds target Linux on x86_64 and aarch64, and macOS on aarch64 (Apple silicon), with clang and gcc. Bare-metal Cortex-M, Cortex-R and RISC-V are in scope too, with their tests run under QEMU in CI, not just compiled. Windows and MSVC are out of scope: no Windows platform, no MSVC toolchain, no Windows-specific code paths.

## Consequences

- Intel Macs aren't supported. nixpkgs dropped x86_64-darwin in 26.11, and cc_kitt's development tooling comes from nixos-unstable, so an Intel Mac can't run it. Dropped on 2026-12-30; before then, macOS on x86_64 was in scope.
- hermetic-llvm (ADR-0001) is clang-only, so gcc needs a second toolchain.
- Code that must also run on bare metal works without exceptions and, ideally, without the heap. This binds the in-house test framework (`docs/notes/bare-metal-single-toolchain.md`).
