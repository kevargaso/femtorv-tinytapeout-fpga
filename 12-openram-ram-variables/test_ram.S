.equ UART_BASE, 0x400000
.equ IO_UART_DAT, 8
.equ IO_UART_CNTL, 16
.equ STACK_TOP, 0x00020080     # pila OpenRAM: 0x00020000 - 0x0002007F (32 palabras)
                               # variables OpenRAM: 0x00030000 - 0x0003007F (ram.ld)

.section .text
.global _start
_start:
	li   sp, STACK_TOP
	la   t0, contador
	sw   zero, 0(t0)           # contador = 0

loop:
	la   a0, hello
	call putstring
	la   t0, contador
	lw   a0, 0(t0)
	call puthex
	la   a0, crlf
	call putstring

	la   t0, contador          # contador = contador + 1
	lw   t1, 0(t0)
	addi t1, t1, 1
	sw   t1, 0(t0)

	li   a0, 16                # espera 2^16 vueltas, ~1 s a 22.5 MHz
	call wait
	j    loop


puthex:
	addi sp,sp,-12      # save s0, s1, ra on the stack
	sw   s0,0(sp)
	sw   s1,4(sp)
	sw   ra,8(sp)
	mv   s0, a0
	li   s1, 28
.L4:
	srl  t0, s0, s1
	andi t0, t0, 15
	la   t1, hexdigits
	add  t1, t1, t0
	lbu  a0, 0(t1)
	call putchar
	addi s1, s1, -4
	bgez s1, .L4

	lw   ra,8(sp)
	lw   s1,4(sp)
	lw   s0,0(sp)
	addi sp,sp,12       # restore sp
	ret


putstring:
	addi sp,sp,-4 # save ra on the stack
	sw   ra,0(sp) # (need to do that for functions that call functions)
	mv   t2,a0
.L1:    lbu  a0,0(t2)
	beqz a0,.L2
	call putchar
	addi t2,t2,1
	j    .L1
.L2:    lw   ra,0(sp) # restore ra
	addi sp,sp,4  # restore sp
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
hello:
	.asciz "Hello World From RAM: 0x"
crlf:
	.asciz "\r\n"
hexdigits:
	.ascii "0123456789ABCDEF"

.section .bss
contador:
	.space 4
