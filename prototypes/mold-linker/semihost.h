/* PROTOTYPE: Arm semihosting, enough to print and exit under QEMU. */
#ifndef SEMIHOST_H
#define SEMIHOST_H

static inline int sh_call(int op, const void *arg) {
  register int r0 __asm__("r0") = op;
  register const void *r1 __asm__("r1") = arg;
#if defined(__thumb__) && __ARM_ARCH_PROFILE == 'M'
  __asm__ volatile("bkpt 0xab" : "+r"(r0) : "r"(r1) : "memory");
#else
  __asm__ volatile("svc 0x123456" : "+r"(r0) : "r"(r1) : "memory");
#endif
  return r0;
}

static inline void sh_write0(const char *s) { sh_call(0x04, s); }
static inline void sh_exit(void) { sh_call(0x18, (const void *)0x20026); }

#endif
