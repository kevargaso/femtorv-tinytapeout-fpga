# 11. Pila de 32 × 32 con OpenRAM

**Objetivo.** Agregar al SoC una memoria OpenRAM de 32 palabras de 32 bits y usarla como pila (stack) del programa.

**Resultado (2026-12-02).** La pila funciona en simulación y en la placa: el firmware guarda y recupera las direcciones de retorno de sus subrutinas en ella, e imprime "Hello World From Stack" cada segundo.

## 1. Contexto

Una pila no es un circuito especial: es memoria RAM a la que apunta el registro `sp` (x2). Cuando una subrutina llama a otra, guarda en la pila lo que no quiere perder, por ejemplo la dirección de retorno `ra`, y lo recupera antes de volver:

```asm
addi sp, sp, -4     # sp baja una palabra
sw   ra, 0(sp)      # guarda ra en la pila
...
lw   ra, 0(sp)      # recupera ra
addi sp, sp, 4      # sp sube una palabra
ret
```

Lo último que se guarda es lo primero que se recupera. Además, la pila crece hacia abajo, hacia direcciones menores.

## 2. Qué se hizo

### 2.1 La memoria en el bus

Se usó la memoria de 1 puerto `sky130_sram_32x32` de la sección 09. Va en una selección libre del decodificador, `cs[4]`, en `0x0002_xxxx`. Así no se pierde la PSRAM, que sigue en `cs[6]`.

| Rango | `cs` | Dispositivo |
|---|---|---|
| `0x0000_xxxx` | `cs[0]` | flash SPI (código) |
| `0x0001_xxxx` | `cs[6]` | PSRAM SPI |
| `0x0002_xxxx` | `cs[4]` | **pila OpenRAM** |
| `0x0040_xxxx` | `cs[5]` | UART |

femto.v:
```verilog
16'h0002: cs= 7'b0010000;   //stack

wire [32:0] stack_dout;
sky130_sram_32x32 #(.VERBOSE(0)) stack (
   .clk0      (clk),
   .csb0      (!(cs[4] & (rd | wr))),
   .web0      (!wr),
   .spare_wen0(1'b0),
   .addr0     (mem_address[6:2]),
   .din0      ({1'b0, mem_wdata}),
   .dout0     (stack_dout)
);

7'b0010000: mem_rdata = stack_dout[31:0];
```

Tres detalles de la instancia:
- `csb0` y `web0` son activos en bajo; por eso van negados.
- La dirección es de 5 bits (`mem_address[6:2]`): 32 palabras. Los bits `[1:0]` se ignoran porque cada palabra tiene 4 bytes.
- La memoria escribe siempre la palabra completa. Por eso en la pila solo se usan `sw` y `lw`.

### 2.2 El mapa de la pila

La pila ocupa de `0x0002_0000` a `0x0002_007F` (128 bytes). Como crece hacia abajo, `sp` arranca justo encima: `li sp, 0x00020080`.

![Mapa de la pila](pila_32x32.png)

*Mapa de la pila: dirección, palabra de la memoria (`addr0`) y lo que guarda cada llamada.*

### 2.3 Firmware

`test_pila.S` sigue el estilo de los ejemplos del profesor (`putstring`, `putchar` y `wait` de `uart_full_demo.S`, `putchar.S` y `wait.S`). `putstring` guarda `ra` en la pila y llama a `putchar`, que guarda `t0`, `t1` y `ra`. Son 2 niveles de llamada y 4 palabras en la pila. Si la pila fallara, `ra` volvería mal y el programa no imprimiría nada.

`test_pila_3memorias.S` es una extensión: copia un texto a la pila y otro a la PSRAM, y cada segundo imprime uno de los tres textos (pila, PSRAM y flash), cambiando de `cs`.

## 3. Resultados

### 3.1 Simulación

El banco de prueba `sim/tb_regfile.v` imprime cada acceso a `cs[4]`. Con el modelo de OpenRAM y con el envoltorio de FPGA sale lo mismo:
```
 53622000 STACK sw addr=0002007c wdata=00000010   <- putstring guarda ra
114777000 STACK sw addr=00020070 wdata=xxxxxxxx   <- putchar guarda t0
123577000 STACK sw addr=00020074 wdata=xxxxxxxx   <- putchar guarda t1
132376000 STACK sw addr=00020078 wdata=00000034   <- putchar guarda ra
307797000 STACK lw addr=00020078                  <- recupera ra
316597000 STACK lw addr=00020074                  <- recupera t1
325397000 STACK lw addr=00020070                  <- recupera t0
```

| Lo que se ve | Qué significa |
|---|---|
| el primer `sw` va a `0x0002007C` | `sp` arrancó en `0x00020080` y bajó una palabra |
| `putchar` baja 3 palabras más | segundo nivel de llamada |
| los `lw` van en orden inverso | se recupera primero lo último que se guardó |
| `xxxxxxxx` en `t0` y `t1` | esos registros no tenían valor antes de la primera llamada |

`sim/tb_pila.gtkw` abre en GTKWave las señales ordenadas por grupos (CPU, registros, bus de la pila, contenido de las palabras 28 a 31 y UART), con marcadores en cada acceso.

### 3.2 Placa

A 22,5 MHz (UART leída 5 s):
```
Hello World From Stack
Hello World From Stack
Hello World From Stack
Hello World From Stack
```

## 4. Cómo reproducirlo

Simulación (desde `sim/`):
```
S="../femto.v ../femtorv32_quark.v ../MappedSPIFlash.v ../MappedSPIRAM.v ../perip_uart.v ../uart.v ../fpga_top.v tb_regfile.v spiflash_original.v"
iverilog -g2012 -o model.vvp $S ../sky130_sram_32x32.v && vvp -n model.vvp
iverilog -g2012 -DDUMP -o dump.vvp $S ../sky130_sram_32x32.v && vvp -n dump.vvp && gtkwave tb_pila.gtkw
```

Firmware:
```
riscv32-unknown-elf-as -march=rv32i -mabi=ilp32 test_pila.S -o test_pila.o
riscv32-unknown-elf-ld -T bram.ld -m elf32lriscv -nostdlib -N -o test_pila.elf test_pila.o
riscv32-unknown-elf-objcopy -O binary test_pila.elf test_pila.bin
```
`bram.ld` es el del repositorio del profesor (`femtoRV/firmware/asm/bram.ld`).

Placa: grabar `imagenes_flash/pila_test_pila_22p5MHz_108173.hex` y abrir `picocom -b 108173 /dev/ttyUSB1`.

## 5. Archivos de esta carpeta

| Archivo | Qué es |
|---|---|
| `femto.v` | SoC con la pila en `cs[4]` |
| `femtorv32_quark.v` | núcleo con el banco de registros de 1 puerto (sección 09) |
| `sky130_sram_32x32.v` / `sky130_sram_32x32_fpga.v` | modelo de OpenRAM / envoltorio para la FPGA |
| `test_pila.S`, `test_pila_3memorias.S` y sus `.bin` | firmware |
| `sim/` | banco de prueba, modelo de flash y vista de GTKWave |
| `pila_32x32.png` | mapa de la pila |
| `imagenes_flash/` | imágenes de la flash de los dos firmware |
| `femto_openram_pila.xml`, `.peri.xml`, `.sdc` | proyecto de Efinity |

## 6. Limitaciones

- `test_pila_3memorias.S` no se simuló, porque el banco de prueba no tiene modelo de la PSRAM, y no quedó registro de su salida en la placa.
- Como en la sección 09, Efinity armó las memorias de 1 puerto con flip-flops y no con bloques RAM.

## 7. Créditos

- Prof. Carlos Camargo: el enunciado (instancia `stack` de la clase), y las subrutinas `putchar`, `putstring` y `wait` de su repositorio [cicamargoba/VLSI](https://github.com/cicamargoba/VLSI).
