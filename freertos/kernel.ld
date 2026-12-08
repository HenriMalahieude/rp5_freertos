ENTRY(_start)              /* sets ELF e_entry; cosmetic for a raw binary,
                              but keeps kernel.elf debuggable */

STACK_SIZE = 0x10000;      /* 64 KiB: EL1 startup + exception stack.
                              Task stacks are separate — see below. */

SECTIONS
{
    . = 0x200000;          /* must equal kernel_address in config.txt */

    .text : {
        KEEP(*(.text.boot))     /* _start, pinned to offset 0 */
        *(.text .text.*)
    }

    . = ALIGN(2048);
    .vectors : {
        KEEP(*(.vectors))       /* VBAR_EL1 requires 2 KiB alignment */
    }

    .rodata : ALIGN(8) { *(.rodata .rodata.*) }

    .data   : ALIGN(8) {
        *(.data .data.*)
        *(.got .got.plt)        /* insurance; usually empty with -no-pie */
    }

    .bss (NOLOAD) : ALIGN(16) {
        __bss_start = .;
        *(.bss .bss.*)
        *(COMMON)
        . = ALIGN(16);          /* lets start.S clear with 16-byte stp */
        __bss_end = .;
    }

    .stack (NOLOAD) : ALIGN(16) {
        __stack_bottom = .;
        . += STACK_SIZE;
        __stack_top = .;
    }

    /DISCARD/ : {
        *(.comment)
        *(.note.*)
        *(.eh_frame)
        *(.eh_frame_hdr)
    }

    ASSERT( _start == 0x200000, "_start must be the first byte of the image" )
}
