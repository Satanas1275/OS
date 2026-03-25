ENTRY(_start)

SECTIONS {
    . = 0x8000;

    .text : {
        KEEP(*(.text._start))   /* _start absolument en premier */
        *(.text*)
    }

    .rodata : { *(.rodata*) }
    .data   : { *(.data*) }

    /DISCARD/ : {
        *(.bss*)                /* pas de BSS — on n'a pas d'allocateur */
        *(.comment*)
        *(.eh_frame*)
    }
}