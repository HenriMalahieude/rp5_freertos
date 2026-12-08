//Claude wrote most of this code//
    .section .vectors, "ax"
    .align 11                       /* 2 KiB — VBAR_EL1's low 11 bits are RES0 */

    .macro vector_entry label
    .align 7                        /* each slot is 128 bytes */
    b   \label
    .endm

    .global _freertos_vector_table
_freertos_vector_table:

    /* Current EL with SP_EL0 — exceptions taken while a task was running */
    vector_entry FreeRTOS_SWI_Handler   /* 0x000  Sync  <- SVC 0 from portYIELD() */
    vector_entry FreeRTOS_IRQ_Handler   /* 0x080  IRQ   <- timer tick */
    vector_entry hang                   /* 0x100  FIQ   */
    vector_entry hang                   /* 0x180  SError */

    /* Current EL with SP_ELx — exceptions taken in kernel/handler context */
    vector_entry FreeRTOS_SWI_Handler   /* 0x200 */
    vector_entry FreeRTOS_IRQ_Handler   /* 0x280 */
    vector_entry hang                   /* 0x300 */
    vector_entry hang                   /* 0x380 */

    /* Lower EL, AArch64 — nothing runs below EL1, so these are all faults */
    vector_entry hang                   /* 0x400 */
    vector_entry hang                   /* 0x480 */
    vector_entry hang                   /* 0x500 */
    vector_entry hang                   /* 0x580 */

    /* Lower EL, AArch32 */
    vector_entry hang                   /* 0x600 */
    vector_entry hang                   /* 0x680 */
    vector_entry hang                   /* 0x700 */
    vector_entry hang                   /* 0x780 */

hang:
    mov w9, #10
    bl blink_status
    b   hang
