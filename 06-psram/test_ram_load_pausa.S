# Based on test_ram_load.S (Nicolas Hinestroza, 2026-10-28).
# Writes "Hello World" to the SPI RAM, reads it back and prints it.
# Change: after the text it waits about 1 second and then sends CR + LF.

 .section .text
.global _start
_start:
    nop
    lui   t1, 0x400
    addi  t1, t1, 8            # t1 = 0x00400008 (UART TX data)
    lui   t2, 0x400
    addi  t2, t2, 16           # t2 = 0x00400010 (UART TX ctrl/status)
    lui   t0, 0x10             # t0 = 0x00010000 (Base RAM SPI)

    # ---- Escribe 3 palabras (12 bytes) a la RAM SPI ----
    li    t3, 0x6C6C6548        # "Hell" en little-endian
    sw    t3, 0(t0)
    li    t3, 0x6F57206F        # "o Wo"
    sw    t3, 4(t0)
    li    t3, 0x00646C72        # "rld\0"
    sw    t3, 8(t0)

restart:
    li    s0, 0                 # Offset de palabra dentro de la RAM (0, 4, 8)

word_loop:
    add   t4, t0, s0
    lw    s1, 0(t4)             # Lectura de palabra completa (32 bits) desde RAM SPI
    li    s2, 4                 # Contador: 4 bytes por palabra

byte_loop:
    andi  a0, s1, 0xFF          # Extrae el byte menos significativo
    beqz  a0, end_of_text       # Si es '\0', termino el texto
    jal   ra, putc

    srli  s1, s1, 8             # Desplaza al siguiente byte de la palabra
    addi  s2, s2, -1
    bnez  s2, byte_loop

    addi  s0, s0, 4             # Avanza a la siguiente palabra
    j     word_loop

end_of_text:
    # ---- Espera ~1 s ----
    # Cada vuelta son 2 instrucciones leidas de la flash: 2 x 8.67 us = 17.33 us a 22.5 MHz.
    # 1 s / 17.33 us = 57692 vueltas.
    li    t3, 57692
delay:
    addi  t3, t3, -1
    bnez  t3, delay

    li    a0, 13                # '\r'
    jal   ra, putc
    li    a0, 10                # '\n'
    jal   ra, putc
    j     restart

# ---- putc: envia el byte de a0 por la UART ----
putc:
    lw    t5, 0(t2)
    andi  t5, t5, 0x200         # Bit 9: tx_busy
    bnez  t5, putc

    sw    a0, 0(t1)             # Escribe dato en UART DATA
    li    t6, 0x08
    sw    t6, 0(t2)             # Pulso tx_wr = 1
    li    t6, 0x00
    sw    t6, 0(t2)             # tx_wr = 0
    ret
