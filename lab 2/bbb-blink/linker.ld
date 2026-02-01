/* linker.ld */
ENTRY(_start)

MEMORY {
  DDR (rwx) : ORIGIN = 0x82000000, LENGTH = 64M
}

SECTIONS {
  . = ORIGIN(DDR);

  .text : {
    *(.text*)
  } > DDR

  .rodata : {
    *(.rodata*)
  } > DDR

  .data : {
    *(.data*)
  } > DDR

  .bss (NOLOAD) : {
    __bss_start__ = .;
    *(.bss*) *(COMMON)
    __bss_end__ = .;
  } > DDR

  /* topo de pilha ~ +16MB */
  _stack_top = ORIGIN(DDR) + 0x01000000;
}
