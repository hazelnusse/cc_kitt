/* PROTOTYPE: mold-vs-lld spike. Throwaway. */
#include "semihost.h"

volatile int counter = 42;   /* .data: must be copied from flash */
volatile int zeroed;         /* .bss: must be zeroed */
const char greeting[] = "rodata ok\n";

int main(void) {
  sh_write0(greeting);
  sh_write0(counter == 42 ? "data ok\n" : "DATA BAD\n");
  sh_write0(zeroed == 0 ? "bss ok\n" : "BSS BAD\n");
  counter = counter + 1;
  sh_write0(counter == 43 ? "data writable\n" : "DATA NOT WRITABLE\n");
  return 0;
}
