# 02. Flujo físico (harden) de `tt_um_femto` con TinyTapeout y simulación post-layout

**Objetivo:** convertir el SoC (System on Chip) FemtoRV `tt_um_femto` en un layout de silicio sky130 con el flujo oficial de TinyTapeout, en un bloque de 4x2 tiles, y comprobar con simulación de compuertas (post-layout) que el circuito resultante ejecuta el firmware.

**Resultado:** el flujo terminó sus 78 pasos en 12 min 41 s. El layout tiene 13 296 celdas, 77,8 % de utilización y un área de 682,64 x 225,76 µm. DRC y LVS pasaron. La verificación de antena falló en 16 redes y el tiempo de setup no se cumple en la esquina lenta (`ss_100C_1v60`). La simulación post-layout de la versión corregida imprime `Hello World from femto UN`; la de la versión fabricada no imprime nada.

## 1. Contexto

El SoC `tt_um_femto` es la implementación del núcleo FemtoRV (de Bruno Levy) que el profesor Carlos Camargo envió al tapeout `ttsky25b` de TinyTapeout. El repositorio del proyecto es https://github.com/cicamargoba/femto_UN y el commit fabricado es `baab83f5b7fe16083744b88fc54fe699873517e1` (5 de noviembre de 2025).

El SoC no tiene memoria interna para el programa. Lee las instrucciones de una flash SPI externa (módulo `MappedSPIFlash.v`) y guarda los datos en una RAM SPI externa (módulo `MappedSPIRAM.v`). Por esa razón, cualquier error en el controlador SPI de la flash impide que el procesador arranque.

En la tarea de clase del 23 de septiembre de 2026 se pidió repetir el flujo físico en local y simular el resultado a nivel de compuertas. Para eso se trabajó con una copia del proyecto, `femto_UN_fix`, que lleva 6 cambios en `MappedSPIFlash.v`. Esos cambios corrigen la secuencia SPI que se describe en la sección 3.3. Por lo tanto, el layout de esta carpeta **no es el chip fabricado**: es la versión corregida, pasada por el mismo flujo y las mismas versiones de herramientas.

Antes de leer los resultados conviene tener claros cinco términos:

| Término | Qué es |
|---|---|
| Harden (flujo físico) | Cadena automática que pasa del Verilog al dibujo de máscaras (GDS): síntesis a celdas estándar, ubicación (placement), árbol de reloj (CTS), ruteo y verificaciones. |
| DRC (Design Rule Check) | Revisa que el dibujo respete las reglas geométricas de la fábrica: anchos mínimos, separaciones, solapes entre capas. Si falla, la fábrica no puede fabricarlo. |
| LVS (Layout vs. Schematic) | Extrae del dibujo los transistores y sus conexiones, y los compara con el netlist sintetizado. Si coincide, el dibujo es eléctricamente el circuito pedido. |
| Antena | Durante la fabricación, una pista de metal larga conectada solo a la compuerta de un transistor acumula carga y puede romper su óxido. La regla limita la relación entre el área de metal y el área de compuerta. Se corrige con diodos de protección o partiendo la pista. |
| Esquina (corner) | Combinación de proceso, temperatura y voltaje con la que se calcula el tiempo. `tt_025C_1v80` es típica (25 °C, 1,80 V); `ss_100C_1v60` es lenta (100 °C, 1,60 V); `ff_n40C_1v95` es rápida (-40 °C, 1,95 V). |

Además, el análisis de tiempo usa dos márgenes (slack). El setup slack indica cuánto sobra antes de que un dato llegue tarde al siguiente flanco de reloj; si es negativo, el circuito no funciona a esa frecuencia. El hold slack indica si un dato cambia demasiado pronto después del flanco; si es negativo, falla a cualquier frecuencia.

## 2. Qué se hizo

1. Primero se clonó el proyecto del profesor y se fijó el commit fabricado (`baab83f`). Luego se hizo la copia `femto_UN_fix` y se le aplicó `correccion_flash/MappedSPIFlash.patch`.
2. Después se instaló `tt-support-tools` en el commit `690a4c847059646d8c2a5c1da263dfd7175568e3` y LibreLane 2.4.2 en un entorno virtual de Python. LibreLane corre dentro de la imagen Docker `ghcr.io/librelane/librelane:2.4.2`, que el flujo descarga solo.
3. El flujo descargó también el PDK (Process Design Kit) sky130A en la revisión `0fe599b2afb6708d281543108caf8310912f54af`, la misma del tapeout.
4. Luego se ejecutó `tt_tool.py --create-user-config` y `tt_tool.py --harden`. La consola completa quedó en `harden_fix.log` (1,5 MB, 18 376 líneas); aquí solo se citan extractos.
5. Por último se simuló el netlist post-layout (`tt_um_femto.pnl.v`) con Icarus Verilog, con el mismo testbench y el mismo firmware para la versión corregida y para el netlist fabricado. Las señales SPI y UART se decodificaron con los scripts del curso.

La configuración que generó `tt_tool.py` está en `proyecto/src/user_config.json` y la configuración completa en `proyecto/src/config_merged.json`. Los valores principales son estos:

| Parámetro | Valor | Significado |
|---|---|---|
| `DIE_AREA` | `0 0 682.64 225.76` | Bloque de 4x2 tiles en µm |
| `CLOCK_PERIOD` | `25` | Reloj de 25 ns (40 MHz) |
| `PL_TARGET_DENSITY_PCT` | `70` | Densidad objetivo del placement |
| `RT_MAX_LAYER` | `met4` | Capa de metal más alta para rutear |
| `RUN_KLAYOUT_DRC` | `0` | El DRC de KLayout no corre en local (sí corre en el precheck oficial) |

## 3. Resultados

### 3.1 Síntesis

Yosys sintetizó el diseño a 8 565 celdas de la librería `sky130_fd_sc_hd`, sin contar relleno ni buffers de reloj. De ellas, 1 512 son flip-flops (`dfxtp_2`) y 2 183 son multiplexores (`mux2_1`). El área de celdas es 93 110,55 µm², y el 34,54 % de esa área corresponde a elementos secuenciales.

synth_stat.rpt:

```
   Number of cells:               8565
     sky130_fd_sc_hd__dfxtp_2     1512
     sky130_fd_sc_hd__inv_2       1321
     sky130_fd_sc_hd__mux2_1      2183
   ...
   Chip area for module '\tt_um_femto': 93110.550400
     of which used for sequential elements: 32160.844800 (34.54%)
```

### 3.2 Layout final

La tabla resume las métricas de `reportes/metrics.csv`. El conteo final de 13 296 instancias es mayor que el de síntesis porque incluye celdas de relleno, celdas de toma de pozo (tap), buffers de reloj y diodos de antena.

| Métrica (`metrics.csv`) | Valor |
|---|---|
| `design__instance__count` | 13 296 |
| `design__instance__utilization` | 0,778348 (77,8 %) |
| `design__die__area` | 154 113 µm² (682,64 x 225,76 µm) |
| `design__core__area` | 149 183 µm² |
| `route__wirelength` | 373 299 µm |
| `antenna_diodes_count` | 132 |
| `magic__drc_error__count` | 0 |
| `design__lint_error__count` | 0 |
| `power__total` | 0,00732 W (7,32 mW, estimación del flujo) |

Este es el layout que salió del tapeout oficial (GitHub Actions, workflow `gds`, run `19103989012`). Corresponde a la versión fabricada, no a la corregida, pero el bloque, las herramientas y la plantilla de 4x2 tiles son los mismos.

![Render del GDS oficial de tt_um_femto](img/gds_render.png)

*Render del GDS de `tt_um_femto` generado por el workflow `gds` de TinyTapeout para el commit `baab83f` (imagen reducida de 6827x2258 a 2000x661 píxeles). Fuente: artefactos del repositorio https://github.com/cicamargoba/femto_UN.*

### 3.3 Verificaciones de fabricación

El resumen de manufacturabilidad de la corrida local es este.

Resumen de `manufacturability.rpt`:

| Verificación | Resultado |
|---|---|
| Antena | falló: 26 pines y 16 redes |
| LVS | pasó |
| DRC | pasó |

El DRC de Magic no encontró errores. Extracto de `harden_fix.log`:

```
[16:13:02] INFO     Check for Magic DRC errors clear.             checker.py:132
```

El LVS de Netgen encontró los mismos dispositivos y las mismas redes en el layout y en el netlist. Extracto de `harden_fix.log`:

```
Circuit 1 contains 11093 devices, Circuit 2 contains 11093 devices.
Circuit 1 contains 11067 nets,    Circuit 2 contains 11067 nets.

Final result:
Circuits match uniquely.
```

La regla de antena falló en 16 redes (26 pines). El flujo ya había insertado 132 diodos de protección, pero no bastaron. Todas las violaciones están en la capa `met3`. La peor red (`_04530_`) tiene una relación de 1 425,87 contra un máximo de 400, es decir, 3,56 veces el límite.

antenna_summary.rpt:

```
│ P / R ┃ Partial ┃ Required ┃ Net     ┃ Pin          ┃ Layer ┃
│ 3.56  │ 1425.87 │ 400.00   │ _04530_ │ _10045_/A2   │ met3  │
│ 3.22  │ 1288.38 │ 400.00   │ net184  │ _12749_/A1   │ met3  │
│ 3.09  │ 1236.91 │ 400.00   │ _04273_ │ fanout675/A  │ met3  │
```

Por otro lado, el precheck oficial de TinyTapeout sobre el GDS fabricado pasó todas sus pruebas, incluidas las de KLayout que no corren en local (`precheck_oficial/results.md`):

| Verificación | Resultado |
|---|---|
| Magic DRC | pasó |
| KLayout FEOL, BEOL, offgrid, zero area | pasó |
| Pin, boundary, power pin, layer y cell name check | pasó |
| urpm/nwell check | pasó |
| Analog pin check | pasó |

### 3.4 Análisis de tiempo (STA) por esquina

El reloj es de 25 ns (40 MHz). La tabla toma las esquinas nominales de `reportes/summary.rpt`.

| Esquina | Setup worst slack | Violaciones de setup | Hold worst slack |
|---|---|---|---|
| `nom_tt_025C_1v80` (típica) | +4,3735 ns | 0 | +0,3015 ns |
| `nom_ss_100C_1v60` (lenta) | -3,1141 ns | 1 163 | +0,8845 ns |
| `nom_ff_n40C_1v95` (rápida) | +6,0565 ns | 0 | +0,0912 ns |
| Peor de las 9 (`Overall`) | -3,5586 ns (`max_ss_100C_1v60`) | 3 478 | +0,0903 ns (`max_ff_n40C_1v95`) |

En la esquina típica el diseño cumple 40 MHz con 4,37 ns de sobra. Sin embargo, en la esquina lenta los caminos llegan hasta 3,56 ns tarde. Con ese peor caso, el periodo mínimo sería 25 + 3,56 = 28,56 ns, unos 35 MHz (cálculo propio a partir del reporte, no medido). El hold se cumple en todas las esquinas; el margen más estrecho es +0,09 ns en la esquina rápida.

El propio flujo lo advierte al final. Extracto de `harden_fix.log`:

```
[16:13:11] WARNING  [OpenROAD.ResizerTimingPostCTS] [RSZ-0062]       flow.py:702
                    Unable to repair all setup violations.
...
[16:13:11] WARNING  [Checker.SetupViolations] Setup violations found flow.py:702
                    in the following corners:
                    * max_ss_100C_1v60
                    * min_ss_100C_1v60
                    * nom_ss_100C_1v60
```

El flujo también reporta violaciones de pendiente máxima (max slew) en las 9 esquinas (162 en la peor) y 1 de capacitancia máxima en la esquina lenta. Además usó un SDC genérico porque el proyecto no define uno propio (`'PNR_SDC_FILE' is not defined. Using generic fallback SDC`).

### 3.5 Simulación post-layout (compuertas)

La simulación usa el netlist que sale del flujo, con pines de alimentación (`VPWR`, `VGND`) y modelos funcionales de las celdas sky130. El testbench `simulacion/tb_gl.v` genera un reloj de 40 ns de periodo (25 MHz), conecta un modelo de flash SPI con el firmware `firmware_flash.hex` (Hello World) y un modelo de FRAM SPI. Cada corrida simula 18,93 ms y tarda unos 5 min 30 s.

run.log (`gl_fix`, ruta acortada):

```
VCD info: dumpfile tt_um_femto_TB.vcd opened for output.
<ruta>/sim/tb_gl.v:136: $finish called at 18927040000 (1ps)

real	5m30.419s
```

Las primeras transacciones SPI de cada netlist, decodificadas con `spi_decode.py`, muestran la diferencia. En la versión corregida el primer comando es `03` (lectura) y llegan los primeros bytes del firmware (`37 03 40 00`, el mismo inicio de `firmware_flash.hex`). En la versión fabricada las dos primeras transacciones envían `06` en lugar de `03`, y las siguientes tienen 65 pulsos de reloj en vez de 64.

Salida de `spi_decode.py` sobre `gl_fix` (corregida):

```
  #  t_CS_low[us]   dur[us] pulsos SCK@CS 1er flanco  MOSI (bytes)                 MISO (bytes)
  0         0.281     7.680     64      0      40ns↑  03 00 00 00 00 00 00 00      00 03 00 00 37 03 40 00
  1         8.041     7.680     64      0      40ns↑  03 00 00 04 00 00 00 00      00 03 00 00 13 03 83 00
total transacciones: 2438
```

Salida de `spi_decode.py` sobre `gl_fabricado` (netlist del tapeout):

```
  #  t_CS_low[us]   dur[us] pulsos SCK@CS 1er flanco  MOSI (bytes)                 MISO (bytes)
  0         0.361     7.760     64      1       0ns↓  06 00 00 00 00 00 00 00      00 06 00 00 00 00 00 00
  1         8.161     7.760     64      1       0ns↓  06 00 00 08 00 00 00 00      00 06 00 00 08 00 00 00
  2        16.001     7.840     65      0      40ns↑  03 00 00 04 00 00 00 00 ??   00 03 00 00 13 03 83 00 ??
total transacciones: 248
```

Como resultado, solo la versión corregida transmite texto por el UART. Salida de `uart_txd.py` (TXD a 8320 ns por bit):

| Simulación | Texto UART decodificado |
|---|---|
| RTL, fuentes fabricadas (`rtl_femto_UN`) | `''` (vacío) |
| RTL, fuentes corregidas (`rtl_femto_UN_fix`) | `'Hello World from femto UN\\n'` |
| Compuertas, netlist fabricado (`gl_fabricado`) | `''` (vacío) |
| Compuertas, netlist corregido (`gl_fix`) | `'Hello World from femto UN\\n'` |

Los 6 cambios del parche están en `MappedSPIFlash.v` y hacen tres cosas. Primero, el divisor de reloj y `SCK` quedan quietos mientras `CS_N` está en alto, con una fase fija para que el primer flanco de `SCK` sea de subida. Segundo, tras el reset la máquina de estados espera el primer `rstrb` del CPU en vez de perderlo. Tercero, la recepción termina en el pulso 64 y guarda el último bit. Extracto del parche:

MappedSPIFlash.patch:

```diff
 always @(negedge clk) begin
-    if (!reset) begin
+    if (!reset | CS_N) begin // divisor quieto sin transaccion
       clk_div     <= 0;
-      div_counter <= 0;
+      div_counter <= divisor; // fase fija: 1er flanco de SCK sube
...
     if (!reset) begin
-      state    <= START;
+      state    <= WAIT_STRB; // no perder el 1er rstrb del CPU
...
-          if(rcv_bitcount == 0) begin
+          if(rcv_bitcount == 1) begin // 64 pulsos
             state         <= START;
+            rcv_data     <= {rcv_data[30:0],MISO}; // ultimo bit
```

### 3.6 Pruebas de instrucciones aisladas

Para saber qué instrucciones fallan en el chip fabricado, se escribieron 32 programas cortos, uno por instrucción o caso (`simulacion/pruebas_instrucciones/*.S`). Cada uno marca con etiquetas el inicio y el fin de la zona de prueba (`*.marcas`). Luego se corrió cada programa en la netlist del chip fabricado y en la de la versión corregida (`tb_short.v`). Finalmente, `analizar_tx.py` revisa en el VCD cada palabra que el núcleo recibe por el bus, y `resumen.py` arma la tabla.

Resultado (`simulacion/pruebas_instrucciones/resumen_resultados.txt`):

| Grupo | Chip fabricado | Corregido |
|---|---|---|
| Aritméticas y lógicas: `add`, `sub`, `xor`, `slt`, `lui`, `auipc`, `srai_2`, `sll_reg3` | correctas | correctas |
| Saltos: `jal`, `jalr`, `beq_notaken`, `bne_taken` | correctas | correctas |
| UART y RAM por escritura: `lw_uart`, `lw_uart_x3`, `sw_uart`, `sw_ram` | correctas | correctas |
| Cargas desde la flash: `lw_flash`, `lh_flash`, `lbu_flash` | fallan | correctas |
| Carga desde la RAM: `lw_ram`, `lw_ram_x2` | fallan | correctas |
| Corrimientos: `slli_1`, `slli_2_mas_1`, `slli_4`, `srli_1` | fallan | correctas |

Las fallas del chip son de dos tipos:
```
lw_flash      CHIP: FALLA: LOAD @0x64 (recibe 000000C8, era CAFEBABE)    CORREGIDO: OK
lw_ram        CHIP: FALLA: fetch @0x48 (recibe 00000090, era 00000013)   CORREGIDO: OK
slli_1        CHIP: FALLA: fetch @0x48 (recibe 00000090, era 00000013)   CORREGIDO: OK
```
- **LOAD:** la carga desde la flash recibe `0x000000C8` en vez del dato (`0xCAFEBABE`).
- **fetch:** la lectura de la instrucción en `0x48` recibe `0x00000090` (la dirección `0x48` corrida un bit) en vez de la instrucción (`0x00000013`, un `nop`).

La netlist corregida solo cambia `MappedSPIFlash.v`, y con ella las 32 pruebas pasan. Por eso las dos fallas se atribuyen al controlador de la flash (DEF-F1 y DEF-F2, secciones 04 y 05).

### 3.7 Limitaciones

- **El layout local no es el chip fabricado.** Corresponde a `femto_UN_fix` (con el parche). No existe GDS fabricado de esta versión.
- **Antena:** la corrida local falla la regla de antena en 16 redes de `met3`. No se intentó corregirlo (por ejemplo con más diodos o limitando el ruteo en `met3`). El precheck oficial de TinyTapeout no incluye una fila de antena en `results.md`, así que esta carpeta no tiene evidencia del estado de antena del chip fabricado.
- **Tiempo:** el diseño no cumple 40 MHz en la esquina lenta (`ss_100C_1v60`), con hasta -3,56 ns de setup. Solo se garantiza en las esquinas típica y rápida.
- **DRC de KLayout:** en local está desactivado (`RUN_KLAYOUT_DRC: 0`); el DRC local es solo el de Magic. Las pruebas de KLayout solo existen para el GDS oficial.
- **Simulación con retardos (SDF) no lograda.** `simulacion/tb_gl_sdf.v` añade `$sdf_annotate` con el SDF de la esquina típica. Icarus Verilog no implementa los `$setuphold` de los modelos sky130 con timing: la compilación emitió 620 avisos `Timing checks are not supported and delayed signal ... will not be driven`, y el UART decodificado de esa corrida sale vacío. Por eso la verificación de tiempo se apoya solo en el STA del flujo (sección 3.4).
- **Modelo de la flash:** `COMANDOS_postlayout.md` dice que la simulación usó el modelo `spiflash.v` de PicoSoC con flanco de subida. Hoy el archivo de esa ruta en el repositorio del curso es idéntico a `spiflash_ORIGINAL_curso.v` (flanco de bajada), y la variante con flanco de subida es `spiflash_MODIFICADO_posedge.v`. Los dos se incluyen; no se pudo confirmar desde los archivos cuál quedó compilado en el `sim.vpp` de septiembre.
- **Comentario del testbench:** `tb_gl.v` dice "10 MHz clock", pero `tck = 40` ns da 25 MHz. El comentario viene del testbench original y no se cambió.
- Los VCD (20 MB a 66 MB) y los `sim.vpp` no se copian por tamaño; los resultados de las tablas se obtuvieron de ellos con los scripts del curso.

## 4. Cómo reproducirlo

Probado en Debian 13. `<ruta>` es la carpeta de trabajo que elijas. Las versiones están fijadas igual que en el tapeout.

Dependencias del host (una sola vez):

```bash
sudo apt-get install -y docker.io git jq make python3-venv python3-pip python3-tk \
     build-essential libffi-dev libssl-dev librsvg2-bin pngquant xz-utils curl
sudo usermod -aG docker $USER          # luego abrir sesion nueva, o usar: sg docker -c "..."
sudo systemctl enable --now docker
```

Proyecto fabricado y copia con la corrección:

```bash
mkdir -p <ruta>/ttsky25b-work && cd <ruta>/ttsky25b-work
git clone https://github.com/cicamargoba/femto_UN.git femto_UN
git -C femto_UN checkout --detach baab83f5b7fe16083744b88fc54fe699873517e1
cp -a femto_UN femto_UN_fix
patch femto_UN_fix/src/MappedSPIFlash.v < <esta carpeta>/correccion_flash/MappedSPIFlash.patch
```

tt-support-tools y LibreLane 2.4.2:

```bash
cd <ruta>/ttsky25b-work
git clone https://github.com/TinyTapeout/tt-support-tools.git tt-support-tools
git -C tt-support-tools checkout --detach 690a4c847059646d8c2a5c1da263dfd7175568e3
cp -a tt-support-tools femto_UN_fix/tt

python3 -m venv venv
venv/bin/pip install --upgrade pip wheel
venv/bin/pip install -r femto_UN_fix/tt/requirements.txt
venv/bin/pip install "librelane==2.4.2"
```

Harden (descarga la imagen Docker y el PDK sky130A `0fe599b` la primera vez; unos 13 min de flujo):

```bash
cd <ruta>/ttsky25b-work/femto_UN_fix
mkdir -p <ruta>/ttsky25b-work/pdk
source <ruta>/ttsky25b-work/venv/bin/activate
export PDK_ROOT=<ruta>/ttsky25b-work/pdk
export PDK=sky130A
./tt/tt_tool.py --create-user-config
./tt/tt_tool.py --harden 2>&1 | tee ../harden_fix.log
```

Las salidas quedan en `femto_UN_fix/runs/wokwi/final/`: `pnl/tt_um_femto.pnl.v` (netlist post-layout con pines de alimentación), `sdf/`, `gds/` y `metrics.csv`. Los reportes de esta carpeta salen de `runs/wokwi/06-yosys-synthesis/reports/`, `45-openroad-checkantennas-1/reports/`, `54-openroad-stapostpnr/` y `70-misc-reportmanufacturability/`.

Simulación post-layout. `<VLSI>` es un clon de https://github.com/cicamargoba/VLSI y `<W>` es `<ruta>/ttsky25b-work`:

```bash
mkdir -p <W>/sim/gl_fix && cd <W>/sim/gl_fix
cp <esta carpeta>/simulacion/tb_gl.v <W>/sim/
cp <esta carpeta>/simulacion/firmware_flash.hex .
cp <W>/femto_UN_fix/runs/wokwi/final/pnl/tt_um_femto.pnl.v .
iverilog -DUSE_POWER_PINS -DFUNCTIONAL -DUNIT_DELAY=#1 -I <VLSI>/tinytapeout -o sim.vpp -s tt_um_femto_TB \
  <W>/sim/tb_gl.v tt_um_femto.pnl.v <VLSI>/femtoRV/cores/sim_spi_flash/spiflash.v \
  <VLSI>/tinytapeout/verilog_model/sky130_fd_sc_hd.v <VLSI>/tinytapeout/cores/sim_spi_ram/spiram.v \
  <VLSI>/tinytapeout/verilog_model/primitives.v
vvp sim.vpp                       # unos 5 min 30 s, genera tt_um_femto_TB.vcd
```

Para el netlist fabricado se repite lo mismo en `<W>/sim/gl_fabricado` cambiando `tt_um_femto.pnl.v` por `<VLSI>/tinytapeout/tt_um_femto.v`.

Análisis (los scripts están en `<VLSI>/CLASES-UNAL/herramientas`):

```bash
H=<VLSI>/CLASES-UNAL/herramientas
python3 $H/spi_decode.py tt_um_femto_TB.vcd --cs tt_um_femto_TB.spi_cs --sck tt_um_femto_TB.spi_clk \
    --mosi tt_um_femto_TB.spi_mosi --miso tt_um_femto_TB.spi_miso --max 6
python3 $H/uart_txd.py tt_um_femto_TB.vcd tt_um_femto_TB.TXD 8320
python3 $H/spi_vcd_annotate.py tt_um_femto_TB.vcd postlayout_spi.vcd --cs tt_um_femto_TB.spi_cs \
    --sck tt_um_femto_TB.spi_clk --mosi tt_um_femto_TB.spi_mosi --miso tt_um_femto_TB.spi_miso
gtkwave postlayout_spi.vcd <esta carpeta>/simulacion/postlayout_spi.gtkw &
```

`correccion_flash/COMANDOS_postlayout.md` tiene la misma secuencia en el formato que se le entregó al profesor.

## 5. Archivos de esta carpeta

| Ruta | Qué contiene |
|---|---|
| `proyecto/info.yaml` | Configuración TinyTapeout: tiles 4x2, `top_module: tt_um_femto`, pinout |
| `proyecto/src/` | Fuentes Verilog de `femto_UN_fix` (con `MappedSPIFlash.v` corregido) y `config.json`, `user_config.json`, `config_merged.json` |
| `proyecto/docs/info.md`, `proyecto/test/` | Hoja de datos y prueba cocotb de la plantilla del proyecto |
| `proyecto/README.md`, `proyecto/LICENSE` | Archivos originales de la plantilla del proyecto |
| `reportes/metrics.csv` | Métricas finales del flujo (296 líneas) |
| `reportes/manufacturability.rpt` | Resumen DRC, LVS y antena |
| `reportes/summary.rpt` | STA post-ruteo en las 9 esquinas |
| `reportes/antenna_summary.rpt` | Lista de violaciones de antena |
| `reportes/synth_stat.rpt`, `reportes/synth_chk.rpt` | Estadísticas y chequeo de la síntesis Yosys |
| `simulacion/tb_rtl.v` | Testbench para simulación RTL |
| `simulacion/tb_gl.v` | Testbench para simulación de compuertas (con `VPWR`/`VGND`) |
| `simulacion/tb_gl_sdf.v` | Igual a `tb_gl.v` más `$sdf_annotate` (ruta del SDF cambiada a relativa) |
| `simulacion/tb_gl_senales_fabricado.v`, `simulacion/tb_gl_senales_fix.v` | Testbenches de compuertas con señales internas del bus para GTKWave |
| `simulacion/pruebas_instrucciones/` | 32 programas de prueba por instrucción, `tb_short.v`, `analizar_tx.py`, `resumen.py` y `resumen_resultados.txt` |
| `simulacion/firmware_flash.hex` | Firmware Hello World usado en todas las simulaciones |
| `simulacion/postlayout_spi.gtkw`, `simulacion/divisor.gtkw` | Vistas de GTKWave (bus SPI y divisor de reloj de `MappedSPIFlash`) |
| `correccion_flash/MappedSPIFlash_ORIGINAL_fabricado.v` | Controlador de flash tal como se fabricó |
| `correccion_flash/MappedSPIFlash_MODIFICADO.v` | Controlador de flash corregido |
| `correccion_flash/MappedSPIFlash.patch` | Diferencia entre los dos (6 cambios) |
| `correccion_flash/spiflash_ORIGINAL_curso.v`, `spiflash_MODIFICADO_posedge.v` | Modelos de simulación de la flash SPI (ver Limitaciones) |
| `correccion_flash/COMANDOS_postlayout.md` | Guía de comandos entregada al profesor (rutas cambiadas a `<ruta>`) |
| `precheck_oficial/results.md`, `precheck_oficial/magic_drc.txt` | Precheck oficial de TinyTapeout del GDS fabricado (run `19103989012`) |
| `img/gds_render.png` | Render reducido del GDS oficial |

## 6. Créditos y referencias

- Proyecto `femto_UN` y envío a TinyTapeout: Prof. Carlos Camargo, https://github.com/cicamargoba/femto_UN
- Material del curso, modelos de simulación y scripts de análisis: https://github.com/cicamargoba/VLSI
- Núcleo FemtoRV: Bruno Levy, https://github.com/BrunoLevy/learn-fpga
- Modelo `spiflash.v`: PicoSoC de Claire Xenia Wolf (YosysHQ), https://github.com/YosysHQ/picorv32
- Herramientas de TinyTapeout: https://github.com/TinyTapeout/tt-support-tools
- LibreLane: https://github.com/librelane/librelane
- PDK sky130: https://github.com/google/skywater-pdk
