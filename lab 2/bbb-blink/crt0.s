/* crt0.s */
    .syntax unified
    .cpu cortex-a8
    .arm

    .global _start
_start:
    /* Desliga IRQ/FIQ e entra em SVC */
    cpsid   if

    /* Seta SP */
    ldr     sp, =_stack_top

    /* Zera .bss */
    ldr     r0, =__bss_start__
    ldr     r1, =__bss_end__
    mov     r2, #0
bss_clear:
    cmp     r0, r1
    it      lt
    strlt   r2, [r0], #4
    blt     bss_clear

    /* Chama main */
    bl      main

hang:
    b       hang
