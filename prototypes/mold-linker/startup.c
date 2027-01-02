/* PROTOTYPE: startup shared by the lld and mold links. The linker provides
 * the five boundary symbols: lld from the linker script, mold through
 * --defsym from the symbols it defines itself. */
#include "semihost.h"

extern unsigned _sidata[], _sdata[], _edata[], _sbss[], _ebss[];
extern unsigned _estack[];
int main(void);

void reset_handler(void) {
  for (unsigned *src = _sidata, *dst = _sdata; dst < _edata;) *dst++ = *src++;
  for (unsigned *dst = _sbss; dst < _ebss;) *dst++ = 0;
  main();
  sh_exit();
  for (;;) {}
}

#if __ARM_ARCH_PROFILE == 'M'
/* Cortex-M: the vector table must sit at the start of flash. */
__attribute__((used, retain, section(".isr_vector")))
const void *vectors[] = {_estack, (void *)reset_handler};
#else
/* Cortex-R: execution starts in ARM state at address 0. */
__attribute__((naked, used, retain, section(".isr_vector")))
void reset_entry(void) {
  __asm__ volatile("ldr sp, =_estack\n b reset_handler");
}
#endif
