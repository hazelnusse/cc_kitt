#!/usr/bin/env bash
# PROTOTYPE: can mold replace lld for Cortex-M and Cortex-R firmware?
#
# Builds one tiny firmware (startup.c + main.c) for Cortex-M0, Cortex-M4 and
# Cortex-R52 boards in QEMU, links it three ways, shows the segments, and runs
# it under QEMU with semihosting:
#   lld          ld.lld with the usual GNU linker script (m4.ld / r52.ld)
#   mold-script  ld.mold with the same linker script
#   mold-flags   ld.mold with no script: --section-order, --physical-image-base,
#                --defsym and -z max-page-size=4 in place of MEMORY / SECTIONS / AT>
# A big-endian (BE8) Cortex-R52 build is linked both ways but not run.
#
# Run from anywhere: prototypes/mold-linker/run.sh
set -uo pipefail
cd "$(dirname "$0")"
root=$(git rev-parse --show-toplevel)

tc=$(ls -d "$(cd "$root" && bazelisk info output_base 2>/dev/null)"/external/*llvm-toolchain-minimal-linux-amd64/bin)
nixbin() { nix build --no-link --print-out-paths --inputs-from "path:$root/tools/nix" "nixpkgs#$1" | tail -1; }
# MOLD=path/to/ld.mold overrides the nixpkgs build.
mold=${MOLD:-$(nixbin mold)/bin/ld.mold}
qemu=$(nixbin qemu)/bin/qemu-system-arm
out=$(mktemp -d)
echo "clang: $("$tc/clang" --version | head -1)"
echo "lld:   $("$tc/ld.lld" --version)"
echo "mold:  $("$mold" --version)"
echo "qemu:  $("$qemu" --version | head -1)"

# name  clang target flags                                      flash       ram_base    ram_end     qemu machine
boards=(
  "m0    --target=thumbv6m-none-eabi -mcpu=cortex-m0 -mthumb    0x00000000  0x20000000  0x20004000  microbit"
  "m4    --target=thumbv7em-none-eabi -mcpu=cortex-m4 -mthumb   0x00000000  0x20000000  0x20400000  mps2-an386"
  "r52   --target=armv8r-none-eabi -mcpu=cortex-r52 -marm       0x00000000  0x10000000  0x10080000  mps3-an536"
  "r52be --target=armebv8r-none-eabi -mcpu=cortex-r52 -marm     0x00000000  0x10000000  0x10080000  -"
)

for line in "${boards[@]}"; do
  read -r name t1 t2 t3 flash ram ram_end machine <<<"$line"
  cflags=("$t1" "$t2" "$t3" -mfloat-abi=soft -ffreestanding -nostdlib -Os -ffunction-sections -fdata-sections)
  script=${name%be}.ld
  emul=armelf_linux_eabi; be=()
  if [[ $name == *be ]]; then emul=armelfb_linux_eabi; be=(--be8); fi
  objs=()
  for src in startup.c main.c; do
    "$tc/clang" "${cflags[@]}" -c "$src" -o "$out/$name-${src%.c}.o" || exit 1
    objs+=("$out/$name-${src%.c}.o")
  done

  declare -A link
  link[lld]="$tc/ld.lld ${be[*]} --gc-sections -T $script"
  link[mold-script]="$mold -m $emul ${be[*]} --gc-sections -T $script"
  link[mold-flags]="$mold -m $emul ${be[*]} --gc-sections -static -e reset_handler -z max-page-size=4 \
    --section-order=\"=$flash .isr_vector TEXT RODATA =$ram DATA BSS\" \
    --physical-image-base=$flash --start-stop \
    --defsym=_sdata=__start_data --defsym=_edata=__stop_data --defsym=_sidata=__phys_start_data \
    --defsym=_sbss=__start_bss --defsym=_ebss=__stop_bss --defsym=_estack=$ram_end"

  for how in lld mold-script mold-flags; do
    elf=$out/$name-$how.elf
    echo
    echo "=================== $name / $how"
    if ! eval "${link[$how]} ${objs[*]} -o $elf" 2>&1 | sed 's/^/  link: /'; then :; fi
    if [[ ! -s $elf ]]; then echo "  -> no output"; continue; fi
    "$tc/llvm-readelf" -lW "$elf" | sed -n '/Program Headers/,/Section to Segment/p' | grep -E 'LOAD|Type' | sed 's/^/  /'
    "$tc/llvm-readelf" -sW "$elf" | grep -E ' (_sidata|_sdata|_edata|_sbss|_ebss|_estack|vectors|reset_entry|reset_handler)$' | awk '{printf "  %-14s %s\n", $8, $2}'
    if [[ $machine != - ]]; then
      echo "  run:"
      timeout 10 "$qemu" -M "$machine" -nographic -semihosting -monitor none -serial none -kernel "$elf" 2>&1 | sed 's/^/    /'
      echo "    (qemu exit ${PIPESTATUS[0]})"
    fi
  done
  unset link
done
rm -rf "$out"
