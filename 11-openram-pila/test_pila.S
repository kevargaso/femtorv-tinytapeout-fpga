.equ UART_BASE, 0x400000
.equ IO_UART_DAT, 8
.equ IO_UART_CNTL, 16
.equ STACK_TOP, 0x00020080     # pila OpenRAM: 0x00020000 - 0x0002007F (32 palabras)

.section .text
.global _start
_start:
	li   sp, STACK_TOP

loop:
	la   a0, hello
	call putstring
	li   a0, 16                # espera 2^16 vueltas, ~1 s a 22.5 MHz
	call wait
	j    loop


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
	.asciz "Hello World From Stack\r\n"
