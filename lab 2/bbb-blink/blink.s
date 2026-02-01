/* BBB — Assembly ARM — Botão (P9_15 / GPIO1_16) -> LED externo (P9_12 / GPIO1_28)
 * Sem interrupção: polling simples no DATAIN. 
 */

    .syntax unified
    .cpu cortex-a8
    .arm

    .global main

/* ===== Bases ===== */
.equ CM_PER_BASE,          0x44E00000
.equ CTRL_BASE,            0x44E10000
.equ GPIO1_BASE,           0x4804C000

/* ===== PRCM ===== */
.equ CM_PER_GPIO1,         0xAC          /* CM_PER_GPIO1_CLKCTRL */

/* ===== GPIO1 Offsets ===== */
.equ GPIO_OE,              0x134
.equ GPIO_DATAIN,          0x138
.equ GPIO_CLEARDATAOUT,    0x190
.equ GPIO_SETDATAOUT,      0x194

/* ===== Control Module (pad mux) offsets =====
 * P9_12 -> GPIO1_28 -> conf_gpmc_be1n  (0x44E10000 + 0x0878)
 * P9_15 -> GPIO1_16 -> conf_gpmc_ad15  (0x44E10000 + 0x083C)
 */
.equ CONF_GPMC_BE1N,       0x0878
.equ CONF_GPMC_AD15,       0x083C

/* ===== Máscaras dos pinos ===== */
.equ LED_EXT_MASK,         (1<<28)       /* GPIO1_28 */
.equ BTN_MASK,             (1<<16)       /* GPIO1_16 */

    .text
    .align 4

main:
    bl  gpio_clock_on
    bl  padmux_config
    bl  gpio_dir_config

loop:
    /* lê botão: se alto -> acende LED, senão apaga */
    ldr r0, =GPIO1_BASE
    ldr r1, [r0, #GPIO_DATAIN]
    ldr r2, =BTN_MASK
    tst r1, r2
    beq btn_low

    /* botão alto: set LED28 */
    ldr r3, =LED_EXT_MASK
    str r3, [r0, #GPIO_SETDATAOUT]
    b   after

btn_low:
    /* botão baixo: clear LED28 */
    ldr r3, =LED_EXT_MASK
    str r3, [r0, #GPIO_CLEARDATAOUT]

after:
    bl  short_delay          /* anti-ruído simples */
    b   loop

/* ===== Clocks ===== */
gpio_clock_on:
    /* Habilita GPIO1: OPTFCLKEN(bit18) + MODULEMODE=0b10 */
    ldr r0, =CM_PER_BASE
    ldr r1, [r0, #CM_PER_GPIO1]
    ldr r2, =0x00040000      /* bit18 */
    orr r1, r1, r2
    orr r1, r1, #0x2
    str r1, [r0, #CM_PER_GPIO1]
    bx  lr

/* ===== Pad mux ===== */
padmux_config:
    /* P9_12 (LED) -> modo7 (GPIO) */
    ldr r0, =CTRL_BASE
    ldr r1, [r0, #CONF_GPMC_BE1N]
    orr r1, r1, #0x7
    str r1, [r0, #CONF_GPMC_BE1N]

    /* P9_15 (botão) -> modo7 + RX enable + pull (0x67 como no seu C) */
    ldr r1, [r0, #CONF_GPMC_AD15]
    orr r1, r1, #0x67
    str r1, [r0, #CONF_GPMC_AD15]
    bx  lr

/* ===== Direção GPIO ===== */
gpio_dir_config:
    ldr r0, =GPIO1_BASE
    ldr r1, [r0, #GPIO_OE]
    /* LED saída: bit=0 */
    ldr r2, =LED_EXT_MASK
    bic r1, r1, r2
    /* Botão entrada: bit=1 */
    ldr r3, =BTN_MASK
    orr r1, r1, r3
    str r1, [r0, #GPIO_OE]

    /* LED começa apagado */
    str r2, [r0, #GPIO_CLEARDATAOUT]
    bx  lr

/* ===== Delay curto (debounce leve) ===== */
short_delay:
    ldr r0, =40000
1:  subs r0, r0, #1
    bne 1b
    bx  lr
