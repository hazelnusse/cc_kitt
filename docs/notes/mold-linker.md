# Can mold replace lld?

*Written 2027-01-02. Verdict: stay on lld. The prototype and its full
results are on the
[`prototype/mold-linker`](https://github.com/hazelnusse/cc_kitt/tree/prototype/mold-linker/prototypes/mold-linker)
branch. Related: [bare-metal-single-toolchain.md](bare-metal-single-toolchain.md).*

## The question

What would have to change for [mold](https://github.com/rui314/mold) to
replace lld, and how would it link Cortex-M and Cortex-R firmware, given that
it reads no `MEMORY` or `SECTIONS`?

## What was tried

One small firmware (copy `.data` from flash, zero `.bss`, print over
semihosting), built with the hermetic clang for a Cortex-M0, a Cortex-M4, a
Cortex-R52 and a big-endian (BE8) R52. It was linked with lld and a linker
script, and with mold 3.0.0 and 3.2.0 using flags, then run under QEMU. On
hosted Linux x86_64, `//tests:smoke_test` was linked with mold through
`--linkopt=--ld-path`.

## Findings

- **Hosted Linux works.** The smoke test passed with llvm's usual link flags.
- **Firmware links only through flags.** mold rejects a typical linker script
  at `MEMORY` and has no plan to support one. Its replacements, mostly
  undocumented, are `--section-order` for placement, `--physical-image-base`
  for load addresses, `--start-stop` with `--defsym` for the startup symbols,
  and `-z max-page-size=4` to stop 64 KiB gaps between segments.
- **Unaligned load addresses.** mold packs each segment's load address right
  after the previous one, so `.data` loads from an odd address. The Cortex-M0
  faults on it; the M4 and R52 tolerate it. Not reported upstream.
- **No region sizes.** Nothing like `LENGTH` exists, so an image that
  overflows flash or RAM links without error. With the default page size the
  R52 image ran past its 32 KiB code memory and faulted at run time.
- **No per-section load addresses.** Load addresses can only be packed in
  sequence, so code can't be placed to be copied into a TCM (inferred from
  the source, not tried).
- **Big-endian** is BE8 only, not BE32.

## What adopting it would take

- **Hosted:** a hermetic mold (the BCR module stops at 2.42.1, the last C++
  release; 3.x is Rust and would come from the release tarballs), and a link
  `cc_args` in `//toolchain` passing `--ld-path`. LTO, sanitizers and mold's
  beta macOS support are untested.
- **Bare metal:** the load-address alignment and region-size checks fixed
  upstream, at the least.

The gain is link speed, which matters only for large links, so it doesn't
justify the work yet.
