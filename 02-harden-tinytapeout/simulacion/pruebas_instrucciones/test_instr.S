# Programa de prueba: un bloque por tipo de instruccion (RV32I), en linea recta.
.section .text
.globl _start
_start:
    # --- ALU registro-inmediato y registro-registro ---
    addi  x5, x0, 5
    addi  x6, x0, 3
    add   x7, x5, x6
    sub   x8, x5, x6
    and   x9, x5, x6
    or    x10, x5, x6
    xor   x11, x5, x6
    slt   x12, x6, x5
    sltu  x13, x6, x5
    andi  x14, x5, 1
    ori   x15, x5, 8
    xori  x16, x5, 15
    slti  x17, x5, 9
    lui   x18, 0x12345
    auipc x19, 0
    # --- corrimientos (en femtorv quark tardan 1 ciclo por bit) ---
    slli  x20, x5, 1
    slli  x20, x5, 2
    slli  x20, x5, 3
    slli  x20, x5, 4
    srli  x21, x18, 5
    srli  x21, x18, 6
    srai  x22, x18, 7
    srai  x22, x18, 8
    sll   x23, x5, x6
    srl   x23, x18, x5
    sra   x23, x18, x6
    # --- saltos ---
    beq   x5, x6, no_tomado
    bne   x5, x6, tomado
no_tomado:
    addi  x24, x0, 1
tomado:
    blt   x6, x5, t2
    addi  x24, x0, 2
t2: bge   x5, x6, t3
    addi  x24, x0, 3
t3: jal   x1, sub1
    j     t4
sub1:
    jalr  x0, 0(x1)
t4:
    # --- lecturas de datos desde la FLASH (.rodata) ---
    la    x25, datos
    lw    x26, 0(x25)
    lw    x26, 4(x25)
    lh    x27, 0(x25)
    lhu   x27, 2(x25)
    lb    x28, 0(x25)
    lbu   x28, 3(x25)
    # --- escritura y lectura en la RAM SPI (0x10000) ---
    li    x29, 0x10000
    sw    x5, 0(x29)
    lw    x30, 0(x29)
    # --- UART (0x400000) ---
    li    x31, 0x400000
    lw    x30, 16(x31)
    li    x30, 'O'
    sw    x30, 8(x31)
fin:
    j     fin

.section .rodata
datos:
    .word 0xCAFEBABE
    .word 0x12345678
