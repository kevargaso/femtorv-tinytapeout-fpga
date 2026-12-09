.equ UART_BASE, 0x400000
.equ IO_UART_DAT, 8
.equ IO_UART_CNTL, 16
.equ STACK_TOP, 0x00020080     # pila OpenRAM: 0x00020000 - 0x0002007F (32 palabras)
.equ STACK_TEXT, 0x00020000    # texto en el fondo de la pila (cs[4])
.equ PSRAM_TEXT, 0x00010000    # texto en la PSRAM SPI (cs[6])

.section .text
.global _start
_start:
	li   sp, STACK_TOP

	la   a0, hello_stack       # copia el texto de la flash a la pila
	li   a1, STACK_TEXT
	li   a2, 7
	call copywords
	la   a0, hello_psram       # copia el texto de la flash a la PSRAM
	li   a1, PSRAM_TEXT
	li   a2, 7
	call copywords

loop:
	li   a0, STACK_TEXT        # cs[4]: pila OpenRAM
	call putwords
	li   a0, 16                # espera 2^16 vueltas, ~1 s a 22.5 MHz
	call wait

	li   a0, PSRAM_TEXT        # cs[6]: PSRAM SPI
	call putwords
	li   a0, 16
	call wait

	la   a0, hello_flash       # cs[0]: flash SPI
	call putwords
	li   a0, 16
	call wait
	j    loop


copywords:
	addi sp,sp,-4       # save t0 on the stack
	sw   t0,0(sp)
.L5:
	lw   t0, 0(a0)
	sw   t0, 0(a1)
	addi a0, a0, 4
	addi a1, a1, 4
	addi a2, a2, -1
	bnez a2, .L5

	lw   t0,0(sp)
	addi sp,sp,4        # restore sp
	ret


putwords:
	addi sp,sp,-16      # save s0, s1, s2, ra on the stack
	sw   s0,0(sp)
	sw   s1,4(sp)
	sw   s2,8(sp)
	sw   ra,12(sp)
	mv   s0, a0
.L6:
	lw   s1, 0(s0)          # one 32-bit word, 4 characters
	li   s2, 4
.L7:
	andi a0, s1, 0xFF
	beqz a0, .L8
	call putchar
	srli s1, s1, 8
	addi s2, s2, -1
	bnez s2, .L7
	addi s0, s0, 4
	j    .L6
.L8:
	lw   ra,12(sp)
	lw   s2,8(sp)
	lw   s1,4(sp)
	lw   s0,0(sp)
	addi sp,sp,16       # restore sp
	ret


putchar:
	addi sp,sp,-12      # save t0, t1, ra on the stack
	sw   t0,0(sp)
	sw   t1,4(sp)
	sw   ra,8(sp)

	li   gp, UART_BASE
	sw   a0, IO_UART_DAT(gp)
	li   t0, 0x08
	sw   t0, IO_UART_CNTL(gp)
	li   t0, 0x00
	sw   t0, IO_UART_CNTL(gp)
	li   t0, 1<<9
.L0:
	lw   t1, IO_UART_CNTL(gp)
	and  t1, t1, t0
	bnez t1, .L0

	lw   ra,8(sp)
	lw   t1,4(sp)
	lw   t0,0(sp)
	addi sp,sp,12       # restore sp
	ret


wait:
	addi sp,sp,-4       # save t0 on the stack
	sw   t0,0(sp)
	li   t0, 1
	sll  t0, t0, a0
.L3:
	addi t0,t0,-1
	bnez t0, .L3

	lw   t0,0(sp)
	addi sp,sp,4        # restore sp
	ret


.section .rodata
.align 2
hello_stack:
	.asciz "Hello World From Stack\r\n"
.align 2
hello_psram:
	.asciz "Hello World From PSRAM\r\n"
.align 2
hello_flash:
	.asciz "Hello World From SPIFlash\r\n"
