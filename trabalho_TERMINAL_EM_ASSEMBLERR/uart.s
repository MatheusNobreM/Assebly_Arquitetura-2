/* Global Symbols */
.global .uart_putc
.global .uart_getc
.global .uart0_setup
.global .uart0
.global _buffer_count
.global _num_count
.global .limpar_buffer
.type .uart_getc, %function
.type .uart_putc, %function


/* Registradores */
.equ UART0_BASE, 0x44E09000
.equ UART0_IER, 0x44E09004

/* Text Section */
.section .text,"ax"
         .code 32
         .align 4
         
        mov r2, #0
	ldr r3, =_buffer_count
	strb r2, [r3]

/********************************************************
UART0 SETUP 
********************************************************/
.uart0_setup:
	stmfd sp!,{r0-r1,lr}
	
	/* Enable UART0 */
    	ldr r0, =UART0_IER
    	ldr r1, =#(1<<0) 
    	strb r1, [r0]
    	ldr r1, =#(1<<1) 
    	strb r1, [r0]
    	
    	 /* UART0 Interrupt configured as IRQ Priority 0 */
    	//UART0 Interrupt number 72
    	ldr r0, =INTC_ILR
   	ldr r1, =#0    
    	strb r1, [r0, #72]
	
	/* Interrupt mask */
    	ldr r0, =INTC_BASE
    	ldr r1, =#(1<<8)    
    	str r1, [r0, #0xc8] //(72 --> Bit 8 do 3º registrador (MIR CLEAR2))  ;  MIRCLEAR2_BASE = C8
	
	ldmfd sp!,{r0-r1,pc}

/********************************************************/
         
/********************************************************
UART0 PUTC (Default configuration)  
********************************************************/
.uart_putc:
    stmfd sp!,{r1-r2,lr}
    ldr     r1, =UART0_BASE

.wait_tx_fifo_empty:
    ldr r2, [r1, #0x14] 
    and r2, r2, #(1<<5)
    cmp r2, #0
    beq .wait_tx_fifo_empty

    strb    r0, [r1]
    ldmfd sp!,{r1-r2,pc}

/********************************************************
UART0 GETC (Default configuration)  
********************************************************/
.uart_getc:
    stmfd sp!,{r1-r2,lr}
    ldr     r1, =UART0_BASE

.wait_rx_fifo:
    ldr r2, [r1, #0x14] 
    and r2, r2, #(1<<0)
    cmp r2, #0
    beq .wait_rx_fifo

    ldrb    r0, [r1]
    ldmfd sp!,{r1-r2,pc}
/********************************************************/

/********************************************************
UART0   
********************************************************/
/********************************************************
UART0 ISR (chamado pela IRQ quando chega caractere)
- Se Enter: processa comando
- Caso contrário: ecoa e salva no buffer
********************************************************/
.uart0:
    stmfd sp!,{r1-r4,lr}

    bl  .uart_getc

    /* Enter pode chegar como '\r' ou '\n' dependendo do terminal */
    cmp r0, #'\r'
    beq .enter_pressed
    cmp r0, #'\n'
    beq .enter_pressed

    /* Ecoa e salva caractere normal */
    bl  .uart_putc
    bl  .save

    ldmfd sp!,{r1-r4,pc}

.enter_pressed:
    bl  .uart0_comandos
    ldmfd sp!,{r1-r4,pc}

/********************************************************
Processa comandos digitados no buffer ao pressionar Enter
********************************************************/
.uart0_comandos:
    stmfd sp!,{r0-r6,lr}

    ldr r0, =prox_linha
    bl  .print_string

    ldr  r3, =_buffer_count
    ldrb r4, [r3]

    /*************** comando: hello ***************/
    mov  r2, #5
    cmp  r4, r2
    bne  .check_led_on

    ldr  r0, =comando1
    ldr  r1, =_buffer
    bl   .memcmp
    cmp  r0, #0
    beq  .do_hello

    @ se NÃO era hello e tem 5 chars, pode ser "blink"
    b    .check_blink5

.do_hello:
    ldr  r0, =hello_resp
    bl   .print_string
    b    .cmd_done

    /*************** comando: blink (5 chars: "blink") ***************/
.check_blink5:
    mov  r2, #5
    cmp  r4, r2
    bne  .check_led_on

    ldr  r0, =comando4        @ "blink \n\r" -> primeiros 5 bytes = "blink"
    ldr  r1, =_buffer
    bl   .memcmp
    cmp  r0, #0
    bne  .check_led_on

    mov  r0, #5              @ padrão
    bl   .blink_led
    ldr  r0, =blink_resp
    bl   .print_string
    b    .cmd_done

    /*************** comando: led on ***************/
.check_led_on:
    mov  r2, #6
    cmp  r4, r2
    bne  .check_time 

    ldr  r0, =comando2
    ldr  r1, =_buffer
    bl   .memcmp
    cmp  r0, #0
    beq  .do_led_on

    @ se NÃO era led on e tem 6 chars, pode ser "blink "
    b    .check_time 

.do_led_on:
    bl   .led_ON
    ldr  r0, =led_on_resp
    bl   .print_string
    b    .cmd_done

    /*************** comando: blink (6 chars: "blink ") ***************/
.check_blink6:
    mov  r2, #6
    cmp  r4, r2
    bne  .check_led_off

    ldr  r0, =comando4        @ primeiros 6 bytes = "blink "
    ldr  r1, =_buffer
    bl   .memcmp
    cmp  r0, #0
    bne  .check_led_off

    @ se tem número em _num, converte; senão usa padrão
    ldr  r3, =_num_count
    ldrb r1, [r3]             @ r1 = qtd dígitos

    cmp  r1, #0
    beq  .blink_default

    ldr  r0, =_num            @ r0 = ptr
    bl   .ascii_dec_to_int    @ r0 = inteiro

    cmp  r0, #0               @ evita 0 (senão vira loop infinito no blink_led)
    bne  .blink_do

.blink_default:
    mov  r0, #5

.blink_do:
    bl   .blink_led
    ldr  r0, =blink_resp
    bl   .print_string
    b    .cmd_done

    /*************** comando: led off ***************/
.check_led_off:
    mov  r2, #7
    cmp  r4, r2
    bne  .check_time

    ldr  r0, =comando3
    ldr  r1, =_buffer
    bl   .memcmp
    cmp  r0, #0
    bne  .check_time

    bl   .led_OFF
    ldr  r0, =led_off_resp
    bl   .print_string
    b    .cmd_done

.cmd_invalid:
    ldr r0, =cmd_invalido
    bl  .print_string

.cmd_done:
    bl  .limpar_buffer
    ldmfd sp!,{r0-r6,pc}

/*************** comando: time ***************/
.check_time:
    mov  r2, #4               @ tamanho de "time"
    cmp  r4, r2
    bne  .cmd_invalid

    ldr  r0, =comando6        @ "time\n\r" (comparar só 4 bytes)
    ldr  r1, =_buffer
    bl   .memcmp
    cmp  r0, #0
    bne  .cmd_invalid

    bl   .print_time          @ imprime HH:MM:SS + \n\r
    b    .cmd_done

/********************************************************
Zera contadores de buffer
********************************************************/
.limpar_buffer:
    stmfd sp!,{r0-r2,lr}

    ldr r0, =_buffer_count
    mov r1, #0
    strb r1, [r0]

    ldr r0, =_num_count
    strb r1, [r0]

    ldmfd sp!,{r0-r2,pc}


 /*   ldr r0, =_buffer
    ldr r3, =_buffer_count
    ldrb r1, [r3]
    bl .memory_clear
    ldr r3, =_buffer_count
    mov r1, #0
    strb r1, [r3]
    
    ldr r0, =_num
    ldr r3, =_num_count
    ldrb r1, [r3]
    bl .memory_clear
    ldr r3, =_num_count
    mov r1, #0
    strb r1, [r3]*/
    
    ldmfd sp!,{r1-r2,pc}
/********************************************************/

.save:
    stmfd sp!,{r0-r4,lr}
    
    cmp r0, #':'
    bleq .fim_save
    cmp r0, #'0'
    bleq .num_save
    cmp r0, #'1'
    bleq .num_save
    cmp r0, #'2'
    bleq .num_save
    cmp r0, #'3'
    bleq .num_save
    cmp r0, #'4'
    bleq .num_save
    cmp r0, #'5'
    bleq .num_save
    cmp r0, #'6'
    bleq .num_save
    cmp r0, #'7'
    bleq .num_save
    cmp r0, #'8'
    bleq .num_save
    cmp r0, #'9'
    bleq .num_save
    //hexadecimais
    ldr r3, =_num_count
    ldrb r2, [r3]
    cmp r2, #0
    bne .num_save
    
    ldr r3, =_buffer_count
    ldrb r2, [r3]
    ldr r1, =_buffer
    strb r0, [r1, r2]
    add r2, r2, #1
    strb r2, [r3]

.fim_save:
    ldmfd sp!,{r0-r4,pc}
    
.num_save:
    ldr r3, =_num_count
    ldrb r2, [r3]
    ldr r1, =_num
    strb r0, [r1, r2]
    add r2, r2, #1
    strb r2, [r3]
    ldmfd sp!,{r0-r4,pc}
	
/*********************************************************/

.print_comando1:
    stmfd sp!,{r0-r1,lr}
    ldr  r0, =hello_resp
    bl   .print_string
    ldmfd sp!,{r0-r1,pc}
    
    
/*********************************************************/

hello:         .asciz "Hello world!!!\n\r"
cmd_invalido:  .asciz "Comando invalido\n\r"
hello_resp:    .asciz "Hello world!!!\n\r"
led_on_resp:   .asciz "LED ON\n\r"
led_off_resp:  .asciz "LED OFF\n\r"
blink_resp:    .asciz "BLINK OK\n\r"

prox_linha:    .asciz "\n\r"
comando1:      .asciz "hello\n\r"
comando2:      .asciz "led on\n\r"
comando3:      .asciz "led off\n\r"
comando4:      .asciz "blink \n\r"
comando5:      .asciz "led \n\r"
comando6:      .asciz "time\n\r"
comando7:      .asciz "set time \n\r"
comando8:      .asciz "cache\n\r"
comando9:      .asciz "goto \n\r"
comando10:     .asciz "reset\n\r"


/* Data Section */
.section .data
.align 4

/* BSS Section */
.section .bss
.align 4

.global _cmd_id
_cmd_id:    .fill 4          @ 0 = nenhum, 1 = blink

.global _cmd_param
_cmd_param: .fill 4          @ parâmetro do comando (ex.: qtd de blinks)

.equ CMD_NONE,  0
.equ CMD_BLINK, 1
.equ BUFFER_SIZE, 16
_num: .fill BUFFER_SIZE
_num_count: .fill 4
_buffer: .fill BUFFER_SIZE
_buffer_count: .fill 4











