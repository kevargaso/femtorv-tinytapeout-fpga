# 08. Controlador SPI unificado de Villa: flash y PSRAM en un solo bus

**Objetivo.** Reemplazar los dos controladores SPI del SoC (uno para la flash y otro para la PSRAM) por el controlador unificado de Villa, que maneja las dos memorias con un solo bus.

**Resultado (2026-12-01 y 02).** En la placa, el SoC imprime alternando "Hello World From PSRAM" (texto leído de la RAM) y "Hello World From SPIFlash" (texto leído de la flash). Funciona igual en un barrido de 3 a 30 MHz.

## 1. Contexto

Hasta la sección 06, el SoC tenía dos controladores independientes: `MappedSPIFlash.v` para el código y `MappedSPIRAM.v` para los datos. El controlador de Villa (`Unified_SPI_Controller.v`) los junta:

- **Un solo bus:** SCK, MOSI y MISO compartidos.
- **Dos selecciones:** `spi_cs_flash_n` y `spi_cs_ram_n`. Las elige el decodificador de `femto.v` según la dirección (`cs[0]` para `0x0000_xxxx`, `cs[6]` para `0x0001_xxxx`).
- **Escritura solo en la RAM:** la flash queda de solo lectura (`wr = (|mem_wmask) & cs_ram`).
- **`WREN` antes de cada escritura a la RAM:** envía `06`. La PSRAM no lo necesita, pero tampoco le molesta (se comprueba abajo).

Unified_SPI_Controller.v:
```verilog
input  wire        cs_flash,  // Bandera: 1 = acceso a Flash SPI
input  wire        cs_ram,    // Bandera: 1 = acceso a RAM SPI
output reg         spi_cs_flash_n,
output reg         spi_cs_ram_n,
wire wr = (|mem_wmask) & cs_ram;
```

## 2. Qué se hizo

### 2.1 Dos líneas en el controlador

Al controlador de Villa solo se le agregó el parámetro `FLASH_OFFSET`. La razón: el bitstream de la FPGA ocupa la flash de `0x000000` a `0x0A0149`, así que el programa del SoC empieza en `0x0A1000`. La versión sin cambios está en `original_villa/`.

Unified_SPI_Controller.v:
```diff
-    parameter CLK_DIV = 2  // Base de tiempo para SCK: periodo SCK = 2 * CLK_DIV ciclos
+    parameter CLK_DIV = 2,  // Base de tiempo para SCK: periodo SCK = 2 * CLK_DIV ciclos
+    parameter [23:0] FLASH_OFFSET = 24'h000000  // Direccion de la flash donde empieza el firmware
-    wire [23:0] spi_addr = cs_ram ? {8'h00, mem_addr[15:2], 2'b00} : {mem_addr[23:2], 2'b00};
+    wire [23:0] spi_addr = cs_ram ? {8'h00, mem_addr[15:2], 2'b00} : FLASH_OFFSET + {mem_addr[23:2], 2'b00};
```

fpga_top.v:
```verilog
defparam tt0.femto0.spi_ctrl.FLASH_OFFSET = 24'h0A1000;
```

### 2.2 Adaptación a la placa

En la placa, la flash y la PSRAM están en pines distintos de la FPGA. Por eso, en `fpga_top.v` el mismo SCK y MOSI van a las dos memorias, y MISO se toma de la que esté seleccionada:

fpga_top.v:
```verilog
wire spi_miso = spi_cs_ram_n ? flash_miso : psram_miso;
assign flash_clk  = spi_sck;      assign psram_clk  = spi_sck;
assign flash_mosi = spi_mosi;     assign psram_mosi = spi_mosi;
assign flash_cs_n = spi_cs_flash_n;
assign psram_cs_n = spi_cs_ram_n;
```

Además, el `femto.v` de Villa usa el puerto `interrupt_request`. Por esa razón el núcleo es `femtorv32_quark_un_irq.v`, la versión con interrupciones del repositorio del profesor.

### 2.3 Firmware

`test_psram_spiflash.S` parte del firmware de Nicolás Hinestroza. Primero escribe "Hello World From PSRAM" en la RAM con 6 `sw`. Luego, en un ciclo, imprime ese texto leyéndolo de `0x0001_0000`. Después imprime "Hello World From SPIFlash" leyéndolo de la flash (`.rodata`). Entre línea y línea espera cerca de 1 s.

test_psram_spiflash.S:
```asm
restart:
    mv    s3, t0                # Texto en la RAM SPI
    jal   s4, print_line
    la    s3, flash_text        # Texto en la flash SPI
    jal   s4, print_line
    j     restart
```

## 3. Resultados

### 3.1 Bus SPI

La captura `captures/fpga_unificado_spi_ram_flash.sr` tiene D0 = CS# de la flash, D1 = SCK, D2 = MOSI, D3 = MISO, D4 = TX de la UART y D5 = CS# de la RAM. Se decodificó con sigrok-cli, una vez por cada CS#:

| CS# | Tramas | Comandos |
|---|---|---|
| flash (D0) | 17 808 | todas `03` (lectura) |
| RAM (D5) | 18 | 6 `06` (WREN), 6 `02` (escritura), 6 `03` (lectura) |

Las primeras tramas de la RAM, por MOSI, muestran el `WREN` seguido de cada escritura del texto:
```
06
02 00 00 00 48 65 6C 6C
06
02 00 00 04 6F 20 57 6F
06
02 00 00 08 72 6C 64 20
```

En la misma captura, la UART (D4, 108 173 baudios) decodifica `Hello World From PSRAM`. Como resultado, el `WREN` no estorba a la PSRAM y el texto vuelve correcto.

### 3.2 Barrido de frecuencias

`barrido_frecuencias.py` compila para cada frecuencia, graba la placa, lee la UART 6,5 s y comprueba que salgan las dos líneas esperadas. La UART del SoC tarda 208 ciclos por bit, así que el baudio cambia con el reloj.

| Reloj (MHz) | PLL (M, C) | UART (baudios) | Resultado |
|---|---|---|---|
| 3 | 23, 256 | 14 398 | correcto |
| 12 | 27, 75 | 57 692 | correcto |
| 18,75 | 27, 48 | 90 144 | correcto |
| 22,5 | 27, 40 | 108 173 | correcto |
| 24 | 23, 32 | 115 184 | correcto |
| 27 | 17, 21 | 129 731 | correcto |
| 30 | 27, 30 | 144 231 | correcto |

A 30 MHz, Efinity reporta un slack de setup de +3,57 ns.

## 4. Cómo reproducirlo

1. Abrir `fpga_unificado.xml` en Efinity 2024.2 y compilar, o grabar directamente `imagenes_flash/unificado_test_psram_spiflash_22p5MHz_108173.hex`.
2. Ver la UART: `picocom -b 108173 /dev/ttyUSB1`.
3. Barrido completo (unos minutos por frecuencia; ojo: modifica `.peri.xml` y `.sdc`):
   ```
   EFINITY_HOME=<ruta a efinity/2024.2> python3 barrido_frecuencias.py
   ```
4. Simulación: `sim/tb_fpga_unificado.v` con el modelo de flash `sim/spiflash_original.v` (Icarus Verilog, `-g2012`).

## 5. Archivos de esta carpeta

| Archivo | Qué es |
|---|---|
| `Unified_SPI_Controller.v` | controlador de Villa + `FLASH_OFFSET` |
| `original_villa/` | `Unified_SPI_Controller.v` y `femto.v` tal como los compartió Villa |
| `femto.v` | SoC con el controlador unificado (Villa) |
| `femtorv32_quark_un_irq.v` | núcleo con interrupciones (repositorio del profesor) |
| `fpga_top.v` | bus compartido en la placa |
| `fpga_unificado.xml`, `.peri.xml`, `.sdc` | proyecto de Efinity (22,5 MHz) |
| `test_psram_spiflash.S`, `test_ram_load_pausa.S` y sus `.bin` | firmware |
| `captures/fpga_unificado_spi_ram_flash.sr` | captura del analizador lógico |
| `sim/` | banco de prueba y modelo de flash |
| `barrido_frecuencias.py` | barrido de 3 a 30 MHz |
| `imagenes_flash/` | imagen de la flash a 22,5 MHz |

## 6. Créditos

- Villa: `Unified_SPI_Controller.v` y su `femto.v`.
- Nicolás Hinestroza: el firmware base de la prueba de RAM.
- Prof. Carlos Camargo: `femtorv32_quark_un_irq.v` y el repositorio [cicamargoba/VLSI](https://github.com/cicamargoba/VLSI).
