.section .text
.globl _start
_start:
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    la x25, datos
    li x29, 0x10000
    li x31, 0x400000
    li x5, 5
    li x6, 3
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
marca_antes:
    lw x7, 16(x31)
    lw x7, 16(x31)
    lw x7, 16(x31)
marca_despues:
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
    addi x0, x0, 0
fin:
    j fin
.section .rodata
datos:
    .word 0xCAFEBABE
    .word 0x12345678
