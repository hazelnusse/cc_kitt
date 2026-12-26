# Bare metal with one toolchain? `-nostdlib` and "bring your own libc"

*Written 2026-12-25. This is a list of things to investigate, not a decision.
Companion to [hosted-libc-options.md](hosted-libc-options.md).*

## The goal

Use one clang (hermetic-llvm's) for hosted Linux/macOS **and** for bare-metal
Cortex-M, Cortex-R and RISC-V tests under QEMU, rather than a separate embedded
toolchain per architecture (`arm-none-eabi-gcc`, Arm Toolchain for Embedded, a
RISC-V GNU toolchain).

## What hermetic-llvm already gives you (verified 2026-12-25)

- clang 23.1.8 with the `arm`, `thumb`, `riscv32` and `riscv64` backends
  (`clang -print-targets`), plus `ld.lld`, `llvm-objcopy`, `llvm-size`, `llvm-nm`.
  The compiler is fully static, so it runs anywhere.
- **Compiling** for Cortex-M4 works today:
  `--target=thumbv7em-none-eabihf -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -ffreestanding`.
- The compiler's own freestanding headers (`<stdint.h>`, `<stddef.h>`, `<stdarg.h>`,
  ...) work.
- Its `platforms/common.bzl` declares no bare-metal Arm or RISC-V platforms, only
  `none` for wasm and BPF. Its README says RISC-V is "hard-wired to rv64gc/lp64d
  while we work out a clean way to configure freestanding targets". So bare metal
  is on the maintainers' minds, but not there yet.

## What was missing in the prototype

A two-file program (`main.c` plus hand-written `startup.c` and `link.ld`) linked
with `-nostdlib -fuse-ld=lld -T link.ld`:

1. **`undefined symbol: __aeabi_uldivmod`**: a plain `uint64_t / uint64_t` needs a
   compiler-runtime helper. clang looks for
   `lib/clang/23/lib/thumbv7em-unknown-none-eabihf/libclang_rt.builtins.a`, which
   doesn't exist in the distribution.
2. **`'string.h' file not found`**: there are no libc headers or libraries for
   `*-none-*` targets.

Everything else (startup code, vector table, linker script) was hand-written.

## What `-nostdlib` actually turns off

| Flag | Effect |
|---|---|
| `-ffreestanding` | When compiling: don't assume a hosted libc (e.g. don't turn `printf` into `puts`). **clang can still emit calls to `memcpy`, `memset`, `memmove` and `memcmp`**, so you must provide them. |
| `-nostartfiles` | When linking: no `crt0`/`crt1.o`/`crti.o`/`crtbegin.o`. You supply the entry point. |
| `-nodefaultlibs` | When linking: no `-lc`, `-lm`, compiler-rt builtins or libc++. |
| `-nostdlib` | Both of the above. |
| `-nostdlib++` | Only drops the C++ library (hermetic-llvm already uses this internally). |
| `-nostdinc` / `-nostdlibinc` | Drop default include paths (all of them / only the libc ones). |

## What "bring your own C library and startup code" requires

Each item is per target (architecture, `-mcpu`, float ABI), not just per architecture.

1. **Compiler runtime builtins (compiler-rt `builtins`).** These provide the Arm
   `__aeabi_*` helpers, 64-bit divide, soft-float and similar. Needed even without
   a libc. hermetic-llvm already builds compiler-rt from source for its targets, so
   adding `thumbv6m`/`thumbv7em`/`thumbv8m.main`/`armv8r`/`riscv32` variants may be
   mostly configuration. You need a variant per float ABI and FPU (Cortex-M0+ soft,
   M4F hard, ...), which is what "multilib" means in embedded toolchains.
2. **A C library.** The candidates:
   - **picolibc.** Designed for this case, small, and works with clang. It is what
     Arm Toolchain for Embedded ships. It has semihosting support (`libsemihost`) and
     a simple stdio hook. It builds with Meson, so it would need Bazel `BUILD` files,
     as hermetic-llvm wrote for glibc and musl. **Most likely choice.**
   - **newlib / newlib-nano.** The traditional `arm-none-eabi-gcc` libc. Autotools,
     larger, gcc-centric. Needs `_write`/`_sbrk`/`_exit` stubs (`libnosys`).
   - **LLVM libc, baremetal mode.** Lives in the llvm-project tree that hermetic-llvm
     already builds, which is attractive for a single-source toolchain. Check its
     current Arm/RISC-V baremetal coverage and whether the llvm-project Bazel overlay
     exposes it.
   - Nothing: some firmware gets by with only freestanding headers plus its own
     `memcpy`/`memset`.
3. **Startup code**, per core family:
   - Cortex-M: a vector table (initial stack pointer plus `Reset_Handler`). Reset
     copies `.data` from flash, zeroes `.bss`, enables the FPU (CPACR) on hard-float
     parts, runs static constructors (`.init_array`), calls `main`, then exits.
   - Cortex-R: the exception vector table is *instructions*, not addresses. It needs
     stacks per processor mode, and often MPU and cache setup. Different code from
     Cortex-M.
   - RISC-V: assembly `_start` that sets `sp` and `gp` and a trap vector (`mtvec`),
     then the same `.data`/`.bss`/constructor steps.
4. **A linker script per board**: memory regions, `.isr_vector`, `.text`, `.data`
   (`AT > FLASH`), `.bss`, `.init_array`, `.ARM.exidx`, and heap/stack symbols
   (`_end`, `__heap_start`) for `sbrk`/malloc. The original plan attached these via
   a `cc_include_linker_script` rule (pattern from `oliverlee/cortex_m`).
5. **A system-call layer**: how `printf` reaches the outside world and how a test
   reports pass/fail. Under QEMU, **semihosting** does both, including the exit code
   that Bazel turns into PASS/FAIL. picolibc supports it directly; newlib uses
   `rdimon`.
6. **C++ runtime**, if C++ is used on target: libc++ configured without threads,
   filesystem, locale or (usually) exceptions and RTTI, plus libc++abi. Or limit
   bare-metal code to the freestanding subset. **This affects the in-house test
   framework's design:** it should work without exceptions, and ideally without the
   heap, if it is to run on target.
7. **Bazel wiring**:
   - `platform()` targets using `@platforms//os:none` plus a cpu constraint
     (`armv7e-m`, `armv8-m`, `armv8-r`, `riscv32`, ...).
   - A `cc_toolchain` (rules_cc toolchain API) with the per-platform flags.
   - The runtimes as `cc_library` targets chosen by the toolchain.
   - Tests run under QEMU via a `--run_under` config or a small wrapper test rule.
     The original plan used `qemu-system-arm` with machines `mps3-an524` (Cortex-M33)
     and `mps3-an536` (Cortex-R52), and `qemu-system-riscv32 -M virt`.
   - Open question: where QEMU comes from hermetically (Nix devShell vs. a Bazel
     Central Registry module vs. a prebuilt archive).

## Paths to "one toolchain"

| Path | One compiler binary? | Effort | Notes |
|---|---|---|---|
| **1. Extend hermetic-llvm upstream** (bare-metal platforms, compiler-rt builtins, picolibc or LLVM libc builds) | Yes | High, shared with upstream | Best end state, and the maintainers already flag freestanding targets as wanted. Start by opening an issue or discussion to see if they would accept it. |
| **2. Your own rules_cc toolchain that reuses hermetic-llvm's clang** (`@llvm_toolchain_minimal…//:bin/clang`) plus compiler-rt builtins and picolibc built in your repo | Yes | Medium–high | Fully under your control. Duplicates work hermetic-llvm does for hosted targets. A good step toward path 1. |
| **3. Arm Toolchain for Embedded** (prebuilt clang + picolibc + multilib runtimes for Cortex-M/R/A) | No: a second clang build of the same LLVM family | Low for Arm | Ready-made. Covers Arm only, so RISC-V still needs path 2 or a GNU toolchain. |
| **4. GNU toolchains** (`toolchains_arm_gnu` with newlib, RISC-V GNU) | No: gcc | Low | Ready-made. Adds gcc coverage on bare metal, which is arguably a benefit. |

**Verdict at the time of writing:** one *compiler binary* for everything is
practical, because clang is multi-target. One *ready-made package* with every
runtime and libc is not available today. Bazel's toolchain resolution hides
multiple toolchains from users (`bazel test //... --platforms=//platforms:cortex_m33`
picks the right one), so the real cost of several toolchains is maintenance, not
usability. A sensible order is path 3 or 4 first to get bare-metal tests running,
then path 2 or 1 if keeping one compiler proves worth it.

## Reproducing the prototype

The files were `main.c` (`return (int)(a / b);` with `volatile uint64_t` operands),
`startup.c` (vector table + `Reset_Handler` as described in item 3) and `link.ld`
(FLASH at `0x0`, RAM at `0x20000000`):

```sh
CLANG=$(bazel info output_base)/external/llvm++llvm_toolchain_minimal+llvm-toolchain-minimal-linux-amd64/bin/clang
F=(--target=thumbv7em-none-eabihf -mcpu=cortex-m4 -mfpu=fpv4-sp-d16 -mfloat-abi=hard -ffreestanding -O2)
$CLANG $F -c main.c startup.c                                  # OK
$CLANG $F -nostdlib -fuse-ld=lld -Wl,-T,link.ld main.o startup.o -o fw.elf
# ld.lld: error: undefined symbol: __aeabi_uldivmod             # missing builtins
$CLANG $F -print-libgcc-file-name                              # where builtins are expected
```

(The `F=(...)` array syntax is zsh/bash; the repository path name may change with
module versions.)
