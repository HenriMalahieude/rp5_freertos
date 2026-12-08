// Claude wrote most of this code //
    .section .text.boot, "ax"
    .global _start
_start:
    mrs  x0, mpidr_el1
    ubfx x0, x0, #8, #8
    cbz  x0, 1f
0:  wfe                                 /* cores 1-3 park; FreeRTOS is single core only */
    b    0b
1:
    mrs  x0, CurrentEL
    lsr  x0, x0, #2
    cmp  x0, #1
    b.eq el1_entry                      /* already EL1? nothing to do */

    mrs  x0, cnthctl_el2
    orr  x0, x0, #3                     /* EL1PCTEN|EL1PCEN: let EL1 use the */
    msr  cnthctl_el2, x0                /*   physical counter untrapped      */
    msr  cntvoff_el2, xzr

    mov  x0, #(1 << 31)                 /* HCR_EL2.RW: EL1 is AArch64 */
    msr  hcr_el2, x0

    mov  x0, #0x0800                    /* SCTLR_EL1 = 0x30d00800:          */
    movk x0, #0x30d0, lsl #16           /*   reserved bits set, MMU+caches off */
    msr  sctlr_el1, x0

    mov  x0, #0x3c5                     /* EL1h, DAIF all masked */
    msr  spsr_el2, x0
    adr  x0, el1_entry
    msr  elr_el2, x0
    eret

#define IO_BANK0    0x1F000D0000ULL
#define SYS_RIO0    0x1F000E0000ULL
#define PADS_BANK0  0x1F000F0000ULL

#define XOR_OFFSET  0x1000
#define SET_OFFSET  0x2000
#define CLR_OFFSET  0x3000

#define RIO_OUT     0x00
#define RIO_OE      0x04

el1_entry:
    ldr  x0, =__stack_top
    mov  sp, x0

    ldr  x0, =__bss_start
    ldr  x1, =__bss_end
2:  cmp  x0, x1
    b.hs 3f
    stp  xzr, xzr, [x0], #16
    b    2b
3:
    bl   pcie_init
    /* ---- measurement point A: GPIO 16 high ---- */
    mov  w2, #1
    lsl  w2, w2, #16                                  /* mask = 1 << 16 */

    ldr  x0, =(PADS_BANK0 + 0x04 + (16 * 4))
    mov  w4, #0x10
    str  w4, [x0]

    ldr  x0, =(IO_BANK0 + 0x04 + (16 * 8))
    mov  w4, #5
    str  w4, [x0]

    ldr  x0, =(SYS_RIO0 + SET_OFFSET + RIO_OE)
    str  w2, [x0]

    ldr  x0, =(SYS_RIO0 + SET_OFFSET + RIO_OUT)
    str  w2, [x0]

    bl   main

4:  mov w9, #5
    bl blink_status
    b 4b
