MEMORY
{
   FLASH (RX) : ORIGIN = 0x00000000, LENGTH = 0x10000  /* code in SPI flash */
   SRAM  (RW) : ORIGIN = 0x00030000, LENGTH = 0x80     /* OpenRAM variables, 32 words */
}

SECTIONS
{
    everything :
    {
        . = ALIGN(4);
        *(.text)
        *(.rodata)
        *(.rodata.*)
    } >FLASH

    .bss (NOLOAD) :
    {
        . = ALIGN(4);
        *(.data)
        *(.bss)
    } >SRAM

    /DISCARD/ :
    {
        *(.riscv.attributes)
        *(.comment)
        *(.symtab)
        *(.strtab)
        *(.shstrtab)
        *(.eh_frame)
    }
}
