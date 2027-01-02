# PROTOTYPE: can mold replace lld? (throwaway, 2027-01-02)

**Question.** What would have to change for mold to replace lld in cc_kitt,
and in particular how would it work for Cortex-M and Cortex-R firmware, and
what would the linker scripts become?

**Run it:** `prototypes/mold-linker/run.sh` (mold 3.0.0 from the repo's
pinned nixpkgs), or `MOLD=/path/to/ld.mold prototypes/mold-linker/run.sh`
for another build. It needs `bazelisk` to have fetched the llvm toolchain, and
takes mold and QEMU from nixpkgs.

It builds one tiny firmware (`startup.c` and `main.c`: copy `.data` from flash,
zero `.bss`, print over semihosting) for a Cortex-M0 (`microbit`), a
Cortex-M4 (`mps2-an386`) and a Cortex-R52 (`mps3-an536`), plus a big-endian
(BE8) R52 that is linked but not run. Each is linked three ways:

| Link | How |
|---|---|
| `lld` | `ld.lld -T m4.ld` (the usual `MEMORY` / `SECTIONS` / `AT>` script) |
| `mold-script` | `ld.mold -T m4.ld`, the same script |
| `mold-flags` | `ld.mold` with no script, the flags below |

## Results (mold 3.0.0 and 3.2.0 behave the same)

| Board | lld | mold with the script | mold with flags |
|---|---|---|---|
| Cortex-M0 | runs | `fatal: unknown linker script token` at `MEMORY` | **UsageFault, UNALIGNED**: `.data`'s load address is `0x149` |
| Cortex-M4 | runs | same error | runs (the unaligned copy is tolerated) |
| Cortex-R52 | runs | same error | runs (the unaligned copy is tolerated) |
| Cortex-R52 BE8 | links | same error | links |

Hosted Linux x86_64: on `main`, `bazelisk test //tests:smoke_test
--linkopt=--ld-path=<nixpkgs ld.mold>` passes, and the binary's `.comment`
reads `mold 3.0.0`, so llvm's Linux link flags (`-no-as-needed`, `-z relro`,
`-z now`, `--build-id=sha1`, `-no-pie`) all work with mold.

## What the linker script becomes

mold reads only `INPUT`, `GROUP`, `OUTPUT_FORMAT`, `VERSION`, `sym = value;`
and (since 3.1) `PROVIDE`; its docs say there is "no plan to support any
additional linker script features". The replacement is a set of flags, most
of them undocumented (read from `src/cmdline.rs` and `tests/*.sh`):

| Linker script | mold |
|---|---|
| `MEMORY { FLASH ...; RAM ... }` and `> FLASH` / `> RAM` | `--section-order="=0x0 .isr_vector TEXT RODATA =0x20000000 DATA BSS"` (`=addr` sets the address, `TEXT`/`RODATA`/`DATA`/`BSS` are section groups, `.name` a section, `!sym` defines a symbol, `%N` aligns) |
| `AT > FLASH`, `LOADADDR(.data)` | `--physical-image-base=0x0`: load addresses packed one segment after another from there |
| `_sdata`, `_edata`, `_sbss`, `_ebss`, `_sidata` | `--start-stop` gives `__start_data`, `__stop_data`, `__phys_start_data`, `__start_bss` and `__stop_bss`, renamed with `--defsym=_sdata=__start_data` and so on |
| `_estack = ORIGIN(RAM) + LENGTH(RAM)` | `--defsym=_estack=0x20400000` |
| `KEEP(*(.isr_vector))` | `__attribute__((used, retain))` on the vector table (`SHF_GNU_RETAIN`) |
| `ENTRY(reset_handler)` | `-e reset_handler` |
| (implicit: no page gaps) | `-z max-page-size=4`. Without it mold aligns segments to 64 KiB, leaving 128 KiB of flash gaps in a 400-byte image and pushing the R52's image past its 32 KiB ATCM |

## What would need to change

**In mold (for bare metal).**
1. **Align load addresses.** `--physical-image-base` packs each segment's
   load address right after the previous segment's end, ignoring alignment
   (`src/chunks/mod.rs`, the `physical_image_base` loop). `.data` then loads
   from an odd address: fatal on ARMv6-M (Cortex-M0/M0+), and fatal anywhere
   the copy uses `LDM`/`LDRD`. lld aligns it (`0x120`, `0x14c`, `0x180`). No
   flag works around it: `%N` in `--section-order` moves run addresses, not
   load addresses. Not reported upstream yet (the closest are
   rui314/mold#1514 and #1143).
2. **Memory-region sizes.** There is no `LENGTH`, so nothing stops an image
   from overflowing flash or RAM. The R52 link with 64 KiB pages silently
   produced an image past the end of the 32 KiB ATCM, which faulted at run
   time; lld reports a region overflow at link time.
3. **Per-section load addresses.** Load addresses are only packed in
   sequence, so a function copied into a TCM, or data in a second RAM, can't
   be given its own load address. (Inferred from the code; not tried.)
4. **Synthetic sections.** A static firmware still gets `.got`, `.got.plt`,
   `.eh_frame` and `.eh_frame_hdr`; `.got` sits in RAM ahead of `.data`, so
   the startup code must copy the whole RW segment (`!sym` markers around
   `DATA`), not `__start_data`..`__stop_data`, if anything ever uses it.
5. **Big-endian.** mold handles BE8 only, not BE32 (some older Cortex-R parts,
   such as TI's TMS570, are BE32).

**In cc_kitt (for hosted Linux).**
1. **Provide mold hermetically.** The nixpkgs path only worked because the
   sandbox can see `/nix/store`, an implicit dependency (ADR-0002). The BCR
   `mold` module stops at 2.42.1, the last C++ release, built from source
   with onetbb, zlib, zstd and blake3; 3.x is Rust, so it would come from the
   release tarballs (x86_64 and aarch64 Linux, arm64 macOS, with published
   sha256 digests) or rules_rust.
2. **Select it in the toolchain.** A link `cc_args` with `--ld-path=<mold>` in
   `//toolchain`, which comes after llvm's `-fuse-ld=lld`, plus the binary as
   a toolchain input so sandboxed and remote links have it.
3. **Untested:** LTO and ThinLTO (mold loads the compiler's LTO plugin, which
   the hermetic distribution may not ship), sanitizers, and macOS (mold 3.1
   added Mach-O and Windows linking as a beta).

## Verdict

- **Hosted Linux:** mold can replace lld with modest toolchain work
  (hermetic binary, one `cc_args`). The gain is link speed, which matters
  only for large links.
- **Cortex-M / Cortex-R:** not a drop-in. Every linker script becomes a flag
  list, region-size checking and per-section load addresses are lost, and the
  load-address alignment bug breaks ARMv6-M outright. Stay on lld for bare
  metal; file the alignment bug upstream if mold is wanted there later.
- Results are from QEMU, which is at least as permissive as hardware about
  unaligned access on the M4 and R52.
