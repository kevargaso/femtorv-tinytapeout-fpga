# 12. RAM para variables con OpenRAM

**Objetivo.** Agregar una segunda memoria OpenRAM de 32 × 32 al SoC, esta vez como memoria de datos con nombre: las variables del programa.

**Resultado (2026-12-02).** En simulación, el firmware guarda un contador en `0x0003_0000`, lo lee, lo imprime y lo incrementa. En la placa, la imagen se compiló, se grabó y la flash se verificó.

## 1. Contexto

En C, una variable global como `int contador;` tiene una dirección fija durante todo el programa. Se diferencia de la pila (sección 11) en cómo se usa:

| | Pila | Variables |
|---|---|---|
| Cómo se llega | con `sp`: `sw ra, 0(sp)` | por su nombre: `la t0, contador` y luego `lw`/`sw` |
| Cuánto dura el dato | hasta que la subrutina vuelve | todo el programa |
| Quién decide la dirección | el programa, al mover `sp` | el enlazador |

## 2. Qué se hizo

### 2.1 La memoria en el bus

Es otra instancia de `sky130_sram_32x32`, igual a la de la pila, en `cs[3]` (`0x0003_xxxx`):

| Rango | `cs` | Dispositivo |
|---|---|---|
| `0x0000_xxxx` | `cs[0]` | flash SPI (código y textos fijos) |
| `0x0001_xxxx` | `cs[6]` | PSRAM SPI |
| `0x0002_xxxx` | `cs[4]` | pila OpenRAM |
| `0x0003_xxxx` | `cs[3]` | **variables OpenRAM** |
| `0x0040_xxxx` | `cs[5]` | UART |

femto.v:
```verilog
16'h0003: cs= 7'b0001000;   //sram

wire [32:0] sram_dout;
sky130_sram_32x32 #(.VERBOSE(0)) sram (
   .clk0      (clk),
   .csb0      (!(cs[3] & (rd | wr))),
   .web0      (!wr),
   .spare_wen0(1'b0),
   .addr0     (mem_address[6:2]),
   .din0      ({1'b0, mem_wdata}),
   .dout0     (sram_dout)
);

7'b0001000: mem_rdata = sram_dout[31:0];
```

### 2.2 El enlazador

El enlazador del profesor (`bram.ld`) pone todo en la flash. Para que las variables vayan a la RAM, `ram.ld` agrega una región nueva:

ram.ld:
```
MEMORY
{
   FLASH (RX) : ORIGIN = 0x00000000, LENGTH = 0x10000  /* code in SPI flash */
   SRAM  (RW) : ORIGIN = 0x00030000, LENGTH = 0x80     /* OpenRAM variables, 32 words */
}

    .bss (NOLOAD) :
    {
        . = ALIGN(4);
        *(.data)
        *(.bss)
    } >SRAM
```

`NOLOAD` indica que esa zona no va en el `.bin`. La RAM arranca vacía, así que el programa le da el valor inicial a cada variable.

### 2.3 Firmware

`test_ram.S` declara `contador` en `.bss`. Primero lo pone en 0. Luego, en cada vuelta, imprime "Hello World From RAM: 0x" con el contador en hexadecimal (`puthex`), le suma 1 y espera cerca de 1 s.

test_ram.S:
```asm
	la   t0, contador
	sw   zero, 0(t0)           # contador = 0
	...
	la   t0, contador          # contador = contador + 1
	lw   t1, 0(t0)
	addi t1, t1, 1
	sw   t1, 0(t0)

.section .bss
contador:
	.space 4
```

El enlazador ubicó la variable donde se esperaba:
```
$ riscv32-unknown-elf-nm test_ram.elf
00030000 b contador
```

## 3. Resultados

### 3.1 Simulación

`sim/tb_regfile.v` imprime cada acceso a `cs[3]`. Con el modelo de OpenRAM y con el envoltorio de FPGA sale lo mismo:
```
   44866000 SRAM sw addr=00030000 wdata=00000000   <- contador = 0
 7321416000 SRAM lw addr=00030000                  <- lee contador para imprimirlo
10745604000 SRAM lw addr=00030000                  <- lee contador para sumarle 1
10763203000 SRAM sw addr=00030000 wdata=00000001   <- guarda contador = 1
UART: Hello World From RAM: 0x00000000
```

### 3.2 Placa

La imagen `imagenes_flash/ram_test_ram_22p5MHz_108173.hex` se grabó con `Flash verify successful`. Si la RAM guarda bien, en picocom el número sube en cada línea:
```
Hello World From RAM: 0x00000000
Hello World From RAM: 0x00000001
Hello World From RAM: 0x00000002
```

## 4. Cómo reproducirlo

Firmware:
```
riscv32-unknown-elf-as -march=rv32i -mabi=ilp32 test_ram.S -o test_ram.o
riscv32-unknown-elf-ld -T ram.ld -m elf32lriscv -nostdlib -N -o test_ram.elf test_ram.o
riscv32-unknown-elf-objcopy -O binary test_ram.elf test_ram.bin
```

Simulación (desde `sim/`):
```
S="../femto.v ../femtorv32_quark.v ../MappedSPIFlash.v ../MappedSPIRAM.v ../perip_uart.v ../uart.v ../fpga_top.v tb_regfile.v spiflash_original.v"
iverilog -g2012 -o model.vvp $S ../sky130_sram_32x32.v && vvp -n model.vvp
```

Placa: grabar la imagen de `imagenes_flash/` y abrir `picocom -b 108173 /dev/ttyUSB1`.

## 5. Archivos de esta carpeta

| Archivo | Qué es |
|---|---|
| `femto.v` | SoC con la pila (`cs[4]`) y la RAM de variables (`cs[3]`) |
| `ram.ld` | enlazador con la región `SRAM` en `0x0003_0000` |
| `test_ram.S`, `test_ram.bin` | firmware con el contador |
| `sky130_sram_32x32.v` / `sky130_sram_32x32_fpga.v` | modelo de OpenRAM / envoltorio para la FPGA |
| `sim/` | banco de prueba y modelo de flash |
| `imagenes_flash/` | imagen de la flash |
| `femto_openram_ram.xml`, `.peri.xml`, `.sdc` | proyecto de Efinity |

## 6. Limitaciones

- La simulación cubre la primera vuelta: el contador pasa de 0 a 1. La espera de 1 s hace muy larga una simulación de varias vueltas.
- No quedó registrada la salida de la placa: el puerto de la UART estaba ocupado por otra sesión de picocom al momento de grabar.

## 7. Créditos

- Prof. Carlos Camargo: el enunciado (instancia `sram` de la clase), el enlazador `bram.ld` y las subrutinas base del firmware.
