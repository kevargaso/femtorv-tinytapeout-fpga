# 09. Banco de registros con memorias de OpenRAM

**Objetivo.** Cambiar el banco de registros del núcleo FemtoRV, que en el chip fabricado está hecho con flip-flops, por una memoria SRAM generada con OpenRAM de 32 palabras de 32 bits.

**Resultado (2026-12-02).** Se generaron dos memorias: una de 2 puertos (1RW + 1R) y otra de 1 puerto (1RW). El núcleo funciona con cada una: en simulación da el mismo resultado que el original, y en la placa imprime "Hello World" cada segundo a 22,5 MHz.

## 1. Contexto

El banco de registros guarda los 32 registros del RISC-V (x0 a x31). En cada instrucción, por ejemplo `add rd, rs1, rs2`, se leen dos registros y se escribe uno:

| Acción | En el núcleo original |
|---|---|
| leer rs1 y rs2 | en el mismo ciclo, en el estado `WAIT_INSTR` |
| escribir rd | al final de la instrucción |
| forzar x0 = 0 | escribiendo `registerFile[0] <= 0` en cada ciclo |

En el chip fabricado, Yosys convierte ese arreglo en unos 1 100 flip-flops: cerca de la mitad del área de la lógica. Una SRAM guarda los mismos bits en menos espacio por bit.

## 2. Generación de las memorias con OpenRAM

OpenRAM (versión 1.2.50) es un compilador de memorias. A partir de un archivo de configuración en Python, dibuja una SRAM completa para sky130: las celdas de bit, los decodificadores, los amplificadores de lectura y el anillo de alimentación. Al final verifica el dibujo con DRC y LVS.

generacion/regfile_32x32.py:
```python
word_size = 32
num_words = 32
num_rw_ports = 1
num_r_ports = 1
num_w_ports = 0
tech_name = "sky130"
nominal_corner_only = True
route_supplies = "ring"
check_lvsdrc = True
uniquify = True
output_name = "regfile_32x32"
output_path = "macro/regfile_32x32"
```

Comando (desde la carpeta de la configuración):
```
PDK_ROOT=<ruta a OpenRAM> <ruta a OpenRAM>/.venv/bin/python3 <ruta a OpenRAM>/sram_compiler.py regfile_32x32.py
```

La de 1 puerto se generó igual con `sky130_sram_32x32.py`. La diferencia es `num_r_ports = 0` y `num_spare_cols = 1`: una columna de repuesto, que agrega el pin `spare_wen0` y hace la palabra de 33 bits.

| Memoria | Puertos | Tamaño (`SIZE` del `.lef`) | Área |
|---|---|---|---|
| `regfile_32x32` | 1RW + 1R | 368,41 × 201,5 µm | 74 235 µm² |
| `sky130_sram_32x32` | 1RW | 287,32 × 152,54 µm | 43 828 µm² |

Cada memoria entrega 5 archivos, guardados en `generacion/`:

| Archivo | Para qué |
|---|---|
| `.gds` | el dibujo físico (layout) |
| `.lef` | contorno y posición de los pines, para OpenLane |
| `_TT_1p8V_25C.lib` | tiempos, para el análisis de temporización |
| `.v` | modelo de comportamiento para simulación |
| `.html` | hoja de datos generada |

## 3. Versión de 2 puertos (`dos_puertos/`)

### 3.1 Por qué 2 puertos

Un puerto de memoria hace una operación por ciclo. Como el núcleo lee rs1 y rs2 en el mismo ciclo, hacen falta dos puertos: el puerto 0 (1RW) lee rs1 o escribe rd, y el puerto 1 (1R) lee rs2.

### 3.2 El registro x0

El original escribía 0 en x0 en cada ciclo. Eso es un tercer acceso, y la memoria solo tiene dos puertos. Por esa razón se quitó esa escritura, y ahora el 0 se fuerza al leer:

femtorv32_quark.v:
```verilog
rs1 <= (instr[19:15] == 5'd0) ? 32'd0 : regs_dout0;
rs2 <= (instr[24:20] == 5'd0) ? 32'd0 : regs_dout1;
```

### 3.3 Un ciclo más por instrucción

La memoria de OpenRAM captura la dirección en el flanco de subida del reloj y entrega el dato en el flanco de bajada. El dato llega medio ciclo tarde para guardarlo en el mismo ciclo. Por eso se agregó el estado `READ_REGS` entre `WAIT_INSTR` y `EXECUTE`:

| Ciclo | Estado | Qué pasa |
|---|---|---|
| 1 | `WAIT_INSTR` | llega la instrucción y se piden rs1 y rs2 |
| 2 | `READ_REGS` | se guardan rs1 y rs2 |
| 3 | `EXECUTE` | se ejecuta |

El costo es pequeño. Cada instrucción se lee de la flash SPI, y eso ya toma unos 64 ciclos.

femtorv32_quark.v:
```verilog
regfile_32x32 #(.VERBOSE(0)) registerFile (
   .clk0 (clk),
   .csb0 (!(regs_read | regs_write)),
   .web0 (!regs_write),
   .addr0(regs_write ? rdId : mem_rdata[19:15]),
   .din0 (writeBackData),
   .dout0(regs_dout0),
   .clk1 (clk),
   .csb1 (!regs_read),
   .addr1(mem_rdata[24:20]),
   .dout1(regs_dout1)
);
```

## 4. Versión de 1 puerto (`un_puerto/`)

Con un solo puerto, rs1 y rs2 se leen uno detrás del otro. El estado `READ_REGS` guarda rs1 y pide rs2, y un estado nuevo, `READ_RS2`, guarda rs2:

| Ciclo | Estado | Único puerto |
|---|---|---|
| 1 | `WAIT_INSTR` | pide rs1 (`mem_rdata[19:15]`) |
| 2 | `READ_REGS` | guarda rs1 y pide rs2 (`instr[24:20]`) |
| 3 | `READ_RS2` | guarda rs2 |
| 4 | `EXECUTE` | |

La palabra es de 33 bits por la columna de repuesto. El bit 32 se escribe en 0 (`din0 = {1'b0, writeBackData}`) y `spare_wen0` va a 0.

## 5. Cómo se prueba en la FPGA

El `.v` de OpenRAM solo sirve para simular: tiene retardos (`#`) y valores `x` que no se pueden sintetizar. No existe un conversor automático a FPGA (OpenRAM, issue #198). Por esa razón se escribió a mano un envoltorio para cada memoria (`regfile_32x32_fpga.v` y `sky130_sram_32x32_fpga.v`). Cada envoltorio tiene el mismo nombre, los mismos pines y el mismo comportamiento de flancos.

| Archivo | Se usa en |
|---|---|
| `regfile_32x32.v`, `sky130_sram_32x32.v` (OpenRAM) | simulación con Icarus Verilog |
| `*_fpga.v` (envoltorios) | Efinity |

Nunca se compilan juntos, porque los dos definen el mismo módulo.

## 6. Resultados

| Prueba | 2 puertos | 1 puerto |
|---|---|---|
| Simulación con el modelo de OpenRAM (`hello.bin`) | 40 stores y el texto de la UART, iguales al núcleo original | iguales a la versión de 2 puertos |
| Simulación con el envoltorio de FPGA | idéntica a la del modelo | idéntica a la del modelo |
| Placa a 22,5 MHz (`test_ram_load_pausa.S`) | "Hello World" cada segundo | "Hello World" cada segundo |
| Slack de setup en Efinity | +5,54 ns | +5,24 ns |
| Memoria en la FPGA | 4 bloques EFX_RAM_5K | flip-flops (ver observaciones) |

Salida de la placa con la versión de 1 puerto (UART leída 4 s):
```
Hello World
Hello World
Hello World
Hello World
```

## 7. Cómo reproducirlo

1. Abrir `dos_puertos/femto_openram.xml` o `un_puerto/femto_openram_1rw.xml` en Efinity 2024.2 y compilar.
2. O grabar directo una imagen de `imagenes_flash/`.
3. Ver la UART: `picocom -b 108173 /dev/ttyUSB1`.

## 8. Observaciones

- En la versión de 1 puerto, Efinity no llevó el envoltorio a bloques RAM: lo armó con unos 1 100 flip-flops. Funciona, pero gasta flip-flops. Lo siguiente es separar el bit de repuesto (`spare_wen0`) en su propio arreglo para que vaya a bloques RAM.
- `#(.VERBOSE(0))` en la instancia solo sirve para que el modelo de OpenRAM no imprima cada acceso en la simulación. En el flujo del chip se quita (sección 10).

## 9. Créditos

- OpenRAM (VLSIDA, UC Santa Cruz), [github.com/VLSIDA/OpenRAM](https://github.com/VLSIDA/OpenRAM).
- Prof. Carlos Camargo: el enunciado de la tarea y el núcleo del SoC.
