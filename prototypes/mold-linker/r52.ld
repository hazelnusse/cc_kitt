/* PROTOTYPE: a typical firmware linker script (r52 board in QEMU). */
MEMORY {
  FLASH (rx)  : ORIGIN = 0x00000000, LENGTH = 0x8000
  RAM   (rwx) : ORIGIN = 0x10000000, LENGTH = 0x80000
}
ENTRY(reset_handler)
SECTIONS {
  .isr_vector : { KEEP(*(.isr_vector)) } > FLASH
  .text       : { *(.text*) }            > FLASH
  .rodata     : { *(.rodata*) }          > FLASH
  .ARM.exidx  : { *(.ARM.exidx*) }       > FLASH
  .data : {
    _sdata = .;
    *(.data*)
    . = ALIGN(4);
    _edata = .;
  } > RAM AT > FLASH
  _sidata = LOADADDR(.data);
  .bss (NOLOAD) : {
    _sbss = .;
    *(.bss*) *(COMMON)
    . = ALIGN(4);
    _ebss = .;
  } > RAM
  _estack = ORIGIN(RAM) + LENGTH(RAM);
}
