# 05. Controlador de flash `MappedSPIFlash` arreglado: el SoC corre `hello.bin` sin `fix_shift`

**Objetivo.** Correr en la FPGA de la placa ECB_T8_T113 el SoC FemtoRV con el controlador de flash corregido, usando el `hello.bin` normal (sin desplazar con `fix_shift`).

**Resultado.** Con el arreglo del profesor (DEF-F1 y DEF-F2), un cambio de una línea en el reset (primer pedido perdido, DEF-R1) y el parámetro `FLASH_OFFSET`, la placa imprime "Hello World from femto UN" a 22.5 MHz y 108 173 baudios (23 de noviembre de 2026).

## 1. Contexto

El SoC `tt_um_femto` se fabricó en TinyTapeout con un controlador de flash, `MappedSPIFlash.v`, que tiene defectos. El controlador lee la memoria flash SPI (Serial Peripheral Interface) de donde la CPU saca sus instrucciones. Cada lectura es una trama SPI: el controlador baja `CS_N`, envía el comando `0x03` (lectura) y 24 bits de dirección por MOSI, y luego recibe 32 bits de dato por MISO.

La versión fabricada es la del commit `f15fccd` del repositorio `femto_UN` del profesor Carlos Camargo. Su catálogo de defectos (`femto_UN/test/tools/defects.py`, repositorio [VLSI](https://github.com/cicamargoba/VLSI)) describe tres que afectan el arranque:

| Defecto | Qué pasa | Causa |
|---|---|---|
| DEF-F1 | La flash recibe `0x06` (WREN) en vez de `0x03` (READ) | SCK corre libre; `CS_N` baja en cualquier fase del divisor y el primer bit del comando se pierde. La trama queda con 65 flancos de SCK. |
| DEF-F2 | Los datos llegan desplazados 1 bit | El controlador muestrea MISO un ciclo después del flanco de bajada de SCK, cuando la flash ya cambió al bit siguiente. |
| DEF-R1 | La instrucción de la dirección 0 nunca se ejecuta | Tras el reset el controlador pasa un ciclo en `START`, y la CPU pide su primera instrucción justo en ese ciclo. |

En la sección anterior (el gemelo del chip) se evitaron DEF-F1 y DEF-F2 con el método del profesor: desplazar el firmware 1 bit con `fix_shift.py`. Esta sección los corrige en el RTL (Register Transfer Level, el Verilog del circuito), para que funcione el firmware sin modificar.

Además, en la placa la flash U8 (W25Q80, 1 MB) es compartida. El bitstream de la FPGA ocupa desde la dirección 0x000000 hasta la 0x0A0149 (655 690 bytes). La W25Q80 se borra por sectores de 4096 bytes (4 KB). Por esa razón el firmware va en el primer sector libre, 0x0A1000.

## 2. Qué se hizo

### 2.1. Arreglo del profesor: DEF-F1 y DEF-F2

El profesor corrigió el controlador en el commit `b28ff83` de `femto_UN` (28 de septiembre de 2026). La misma versión está en el repositorio VLSI, `femto_UN/src/MappedSPIFlash.v`, commit `1768059`. Este trabajo toma ese archivo tal cual. Los fragmentos siguientes comparan la versión fabricada (`f15fccd`) con la del profesor (`b28ff83`).

Primero, el divisor que genera SCK se reinicia mientras el controlador espera un pedido (`WAIT_STRB`). Así cada trama empieza en la misma fase del divisor y el primer bit del comando ya no se pierde. Esto corrige DEF-F1.

MappedSPIFlash.v:

```diff
 always @(negedge clk) begin
-    if (!reset) begin
-      clk_div     <= 0;
-      div_counter <= 0;
+    if (!reset || state == WAIT_STRB) begin
+      clk_div      <= 0;
+      clk_div_rise <= 0;      // <-- linea nueva
+      div_counter  <= 0;
     end
     else begin
+      clk_div_rise <= (div_counter == divisor/2);   // <-- linea nueva
```

El registro de SCK (`CLK`) también se pone en 0 en `WAIT_STRB`. Por eso SCK ya está quieto en 0 cuando `CS_N` baja.

MappedSPIFlash.v:

```diff
 always @(negedge clk) begin
-    if (!reset) begin
+    if (!reset || state == WAIT_STRB) begin
       CLK    <= 0;
```

Segundo, el envío cuenta 31 desplazamientos en vez de 32, y termina en 0. Con eso comando y dirección ocupan exactamente 32 pulsos.

MappedSPIFlash.v:

```diff
-          snd_bitcount <= 6'd32;
+          snd_bitcount <= 6'd31;
 ...
-            if(snd_bitcount == 1) begin
+            if(snd_bitcount == 0) begin
```

Tercero, la recepción muestrea MISO con `clk_div_rise`, que se activa a la mitad del periodo del divisor, y captura también el último bit antes de volver a `START`. Esto corrige DEF-F2: los 32 bits del dato llegan sin corrimiento.

MappedSPIFlash.v:

```diff
-      RECEIVE: begin
-        if(clk_div) begin
-          if(rcv_bitcount == 0) begin
-            state         <= START;
-          end
+RECEIVE: begin
+  if(clk_div_rise) begin        // <-- unico cambio en esta linea
+    if(rcv_bitcount == 1) begin
+      rcv_data <= {rcv_data[30:0],MISO};
+      state    <= START;
+    end
```

Como resultado, cada trama tiene 64 pulsos de SCK: 32 para comando y dirección, 32 para el dato.

### 2.2. Parámetro `FLASH_OFFSET`

El firmware está en 0x0A1000, pero la CPU lo pide desde la dirección 0. Por eso se agregó un parámetro que suma un desplazamiento fijo a la dirección que va en la trama. Su valor por defecto es 0, que es el comportamiento del chip. Los fragmentos siguientes comparan la versión del profesor con la de esta carpeta.

MappedSPIFlash.v:

```diff
  parameter divisor    = 2;
+ parameter [23:0] FLASH_OFFSET = 24'h000000;
 ...
-          cmd_addr     <= {8'h03, 2'b00,word_address[19:0], 2'b00};
+          cmd_addr     <= {8'h03, FLASH_OFFSET + {2'b00,word_address[19:0], 2'b00}};
```

El módulo superior de la placa fija el valor con `defparam`, sin tocar el SoC.

fpga_top.v:

```verilog
  // The FPGA bitstream occupies flash 0x000000-0x0A014A, so the CPU code starts at 0x0A1000.
  defparam tt0.femto0.mapped_spi_flash.FLASH_OFFSET = 24'h0A1000;
```

### 2.3. Primera prueba en la placa: SPI correcto, UART en 0x00

Con el controlador del profesor y `FLASH_OFFSET`, se grabó `hello.bin` sin `fix_shift` en 0x0A1000 y se capturó el bus con un analizador lógico a 24 MS/s (`fpga_femto/captures/test_MappedSPIFlash_mod.sr`). Los canales son D0 `CS#`, D1 `CLK`, D2 `MOSI`, D3 `MISO` y D4 `uart_tx`.

El SPI ya funcionaba. El decodificador `spiflash` de sigrok encuentra 23 990 tramas en la captura, y todas son `Read data (READ)` (comando 0x03). Las direcciones van de 0x0A1010 a 0x0A13DC.

![Trama de la dirección 0x0A11A0](img/f2_trama.png)

*Trama que pide la dirección 0x0A11A0: comando 0x03, 64 pulsos y dato 03 AF 03 00 (`lw t5,0(t2)`) sin corrimiento. Los 4 primeros bytes de MISO no cuentan: la flash todavía no contesta.*

Sin embargo, la UART solo mandaba ceros. El decodificador UART a 108 173 baudios encuentra 1338 caracteres en D4, todos 0x00. El terminal (picocom) no muestra nada porque el carácter NUL no tiene letra.

![Tres caracteres NUL en uart_tx](img/f3_uart_nul.png)

*Tres caracteres en `uart_tx` (D4): los 8 bits de datos están en 0 y el bit de stop está bien.*

### 2.4. Simulación: se pierde la primera instrucción (DEF-R1)

El banco de prueba `fpga_femto/sim/tb_fpga_femto.v` simula `fpga_top` completo a 22.5 MHz. La flash es el modelo de PicoSoC (`spiflash_original.v`), que muestrea MOSI en el flanco de subida como la flash real. Tiene cargado `hello.bin` en 0x0A1000 (`firmware_flash.hex`). El banco incluye un detector que cuenta los pedidos de lectura que el controlador no atiende.

Dos señales explican el problema. `rstrb` significa "la CPU pide un dato". `rbusy` significa "el controlador le dice a la CPU que espere". La CPU trabaja en el flanco de subida del reloj y el controlador en el de bajada.

El reset dejaba el controlador en `START`, y `START` no mira `rstrb`. La CPU sube `rstrb` en su primer ciclo, justo cuando el controlador está en `START`. Como `rbusy` sigue en 0, la CPU toma `mem_rdata = 0x00000000` como instrucción (`lb x0,0(x0)`) y salta a la dirección 4. Por eso `lui t1,0x400` (dirección 0) nunca se ejecuta. En la placa los registros arrancan en 0, así que `t1` queda en 8 en vez de 0x400008. Cada `sw` de una letra va a la dirección 8 (la flash) y no al registro de datos de la UART, que sigue en 0x00.

El controlador fabricado tiene el mismo `START` y también pierde ese primer pedido. En el gemelo no se notaba: por DEF-F1 las primeras lecturas devolvían 0xFFFFFFFF, que es `JAL x31,-2`, y ese salto hacia atrás volvía a ejecutar la dirección 0.

Simulación con el reset original (`state <= START`), archivo `evidencia/run_antes_sin_opcion1.log`:

```text
             1044000 cyc1 resetn=1 rstrb=0 rbusy=0 state=0 CS_N=1 instr_rdata=00000000 t1=xxxxxxxx
             1067000 MISSED rstrb: PC=00000000 spi_state=0
...
           184776000 ns  UART 0x00 '.'
           340774000 ns  UART 0x00 '.'
...
missed strobes: 1
```

### 2.5. Arreglo de una línea: el reset deja el controlador en `WAIT_STRB`

El cambio es una sola línea, la 74 del archivo. Al salir del reset el controlador queda listo para atender el primer pedido.

MappedSPIFlash.v:

```diff
 always @(negedge clk) begin
     if (!reset) begin
-      state    <= START;
+      state    <= WAIT_STRB;   // leave reset ready: the CPU strobes rstrb on the first cycle
       rbusy    <= 1'b0;
```

No se pierde nada al saltar `START`. `START` solo pone `CS_N = 1` y `rbusy = 0`, y el reset ya lo hace. También pone los contadores en 0, pero `WAIT_STRB` carga `snd_bitcount = 31` y `RECEIVE` usa `rcv_bitcount = 32` cargado al final de `SEND`. Después de cada lectura el controlador sigue pasando por `START`, pero en ese momento `rbusy` está en 1 y la CPU no puede pedir nada.

El profesor ya había propuesto otra salida en `femto_UN/test/README.md` (regla R1 del firmware): poner un `nop` en la dirección 0. El arreglo de esta carpeta lo resuelve en el hardware y deja el firmware sin cambios.

![Primeros ciclos antes y después del arreglo](img/f1_arranque_antes_despues.png)

*Primeros ciclos en simulación. Arriba, antes del arreglo: `rbusy` no sube con el primer `rstrb` y el PC pasa a 4. Abajo, después: `rbusy` sube a 1.067 µs y el PC se queda en 0 mientras llega la instrucción.*

## 3. Resultados

### 3.1. Simulación

Con el arreglo, el detector marca 0 pedidos perdidos en 3 ms y la UART simulada imprime "Hello World from fe" (la simulación termina a los 3 ms). Archivo `evidencia/run.log`:

```text
             1044000 cyc1 resetn=1 rstrb=0 rbusy=0 state=1 CS_N=1 instr_rdata=00000000 t1=xxxxxxxx
             1089000 cyc2 resetn=1 rstrb=1 rbusy=1 state=2 CS_N=0 instr_rdata=00000000 t1=xxxxxxxx
...
             9667000 FETCH addr=00000000 rdata_al_bajar_rbusy=00400337
            18333000 FETCH addr=00000004 rdata_al_bajar_rbusy=00830313
...
            79133000 STORE addr=00400008 data=00000048 mask=1111
...
           184776000 ns  UART 0x48 'H'
...
          2841949000 ns  UART 0x66 'f'
          2999103000 ns  UART 0x65 'e'
missed strobes: 0
tb_fpga_femto.v:92: $finish called at 3000000000 (1ps)
```

La primera lectura devuelve 0x00400337, que es `lui t1,0x400`. El primer `sw` escribe 0x48 ('H') en 0x00400008, el registro de datos de la UART.

La simulación se volvió a correr el 9 de diciembre de 2026 con iverilog y las fuentes de esta carpeta. La salida fue idéntica a `evidencia/run.log`.

| Prueba en simulación | Pedidos perdidos | Primer carácter UART |
|---|---|---|
| Controlador del profesor, reset en `START` | 1 (a 1 067 000 ps) | 0x00 |
| Controlador del profesor, reset en `WAIT_STRB` | 0 | 0x48 'H' |

### 3.2. Placa

Se grabó la imagen `imagenes_flash/femto_hello_22p5MHz_108173_opcion1.hex` (bitstream más `hello.bin` en 0x0A1000). En picocom a 108 173 baudios la placa mostró "Hello World from femto UN", según la bitácora `informe/informe_fpga_femto.pdf` (sección 5). Con esto el SoC imprime sin `fix_shift`.

La configuración de la placa es la misma del gemelo:

| Parámetro | Valor |
|---|---|
| Placa | ECB_T8_T113 V0.2, revisión `2e7ea76` |
| FPGA | Efinix Trion T20Q144C3 |
| Reloj del SoC | 22.5 MHz (PLL_BR0, M = 27, N = 1, O = 1, C = 40, desde 33.333 MHz) |
| Baudios UART | 108 173 (22.5 MHz / 208) |
| Firmware en la flash | 0x0A1000 |
| `flash_miso` | pull-up débil |
| "Power down flash after programming" | desactivado |
| Jumpers de J13 | 1–4 y 3–2 (`/dev/ttyUSB1`) |

### 3.3. Limitaciones

- No hay captura de pantalla ni archivo de la salida de picocom en la placa. El resultado en hardware consta solo en la bitácora.
- La captura `test_MappedSPIFlash_mod.sr` es de la primera prueba (antes del arreglo de la línea 74). Por eso muestra la UART en 0x00. No hay captura del bus con el arreglo completo.
- Las imágenes a 3 MHz y 24 MHz (`femto_hello_3MHz_14398_opcion1.hex`, `femto_hello_24MHz_115200_opcion1.hex`) se generaron pero no se probaron. No se copiaron.
- No existe una prueba unitaria `MappedSPIFlash_TB.v` para esta versión del controlador. La verificación es la simulación del sistema completo.

## 4. Cómo reproducirlo

### 4.1. Simulación

Desde esta carpeta, con iverilog:

```sh
cd fpga_femto/sim
iverilog -g2012 -o sim.vvp tb_fpga_femto.v spiflash_original.v \
  ../fpga_top.v ../femto.v ../femtorv32_quark.v ../MappedSPIFlash.v \
  ../MappedSPIRAM.v ../perip_uart.v ../uart.v
vvp -n sim.vvp > run.log
tail -n 2 run.log          # missed strobes: 0
gtkwave tb_fpga_femto.vcd tb_fpga_femto.gtkw
```

El modelo de flash lee `firmware_flash.hex` del directorio de trabajo. La simulación genera un VCD de unos 10 MB.

Para ver el defecto DEF-R1, cambia la línea 74 de `MappedSPIFlash.v` a `state <= START;` y repite. El log termina en `missed strobes: 1`.

### 4.2. Placa

1. Abre `fpga_femto/fpga_femto.xml` en Efinity 2024.2 y compila. Las fuentes están junto al proyecto.
2. En Efinity Programmer usa "Combine Multiple Image Files": `fpga_femto.hex` en 0x000000 y `hello.bin` en 0x0A1000. También puedes usar directamente la imagen ya combinada de `imagenes_flash/`.
3. Graba en modo SPI Active con el perfil "Generic Board Profile Using FT2232H". Desde la línea de comandos, después de cargar `setup.sh` de Efinity:

   ```sh
   python3 <efinity>/pgm/bin/efx_pgm/ftdi_program.py -m active \
     -b "Generic Board Profile Using FT2232H" -u ftdi://0x0403:0x6010/1 \
     imagenes_flash/femto_hello_22p5MHz_108173_opcion1.hex
   ```

4. Después de encender la placa, pulsa `CRESET_N` para que la FPGA recargue desde la flash: `<efinity>/bin/python3 -I fpga_femto/creset.py`.
5. Pon los jumpers de J13 en 1–4 y 3–2 y abre el terminal: `picocom -b 108173 /dev/ttyUSB1`.

## 5. Archivos de esta carpeta

| Ruta | Contenido |
|---|---|
| `fpga_femto/MappedSPIFlash.v` | Controlador de flash: arreglo del profesor + `FLASH_OFFSET` + reset en `WAIT_STRB` |
| `fpga_femto/fpga_top.v` | Módulo superior de la placa; fija `FLASH_OFFSET = 0x0A1000`; saca SPI y UART a pines de depuración |
| `fpga_femto/femto.v`, `femtorv32_quark.v`, `MappedSPIRAM.v`, `perip_uart.v`, `uart.v` | Resto del SoC, idéntico al fabricado |
| `fpga_femto/fpga_femto.xml`, `fpga_femto.peri.xml`, `fpga_femto.sdc` | Proyecto de Efinity, Interface Designer (PLL a 22.5 MHz) y restricciones de tiempo |
| `fpga_femto/creset.py` | Pulso de `CRESET_N` por el canal A del FT2232H |
| `fpga_femto/hello.bin` | Firmware Hello World sin `fix_shift` (992 bytes) |
| `fpga_femto/sim/tb_fpga_femto.v` | Banco de prueba del sistema con detector de pedidos perdidos |
| `fpga_femto/sim/spiflash_original.v` | Modelo de flash SPI de PicoSoC |
| `fpga_femto/sim/firmware_flash.hex` | `hello.bin` en formato `$readmemh`, desde 0x0A1000 |
| `fpga_femto/sim/tb_fpga_femto.gtkw` | Vista guardada de GTKWave |
| `fpga_femto/sim/explicacion_arranque.html` | Página que explica el arranque paso a paso |
| `fpga_femto/captures/test_MappedSPIFlash_mod.sr` | Captura del analizador lógico (sigrok/PulseView), primera prueba en la placa |
| `evidencia/run.log` | Salida de la simulación con el arreglo |
| `evidencia/run_antes_sin_opcion1.log` | Salida de la simulación con el reset original en `START` |
| `imagenes_flash/femto_hello_22p5MHz_108173_opcion1.hex` | Imagen de la flash probada en la placa (bitstream + `hello.bin`) |
| `informe/informe_fpga_femto.pdf` | Bitácora del trabajo (4 páginas) |
| `referencia/MappedSPIFlash_fabricado_f15fccd.v` | Controlador fabricado, para comparar |
| `referencia/MappedSPIFlash_profesor_b28ff83.v` | Controlador corregido por el profesor, para comparar |
| `img/f1_arranque_antes_despues.png`, `f2_trama.png`, `f3_uart_nul.png` | Figuras de esta sección |
| `img/camargo_femtorv_spi_65_pulses.png` | Diagrama de los 65 pulsos, del profesor Carlos Camargo |

## 6. Créditos y referencias

- Prof. Carlos Camargo, repositorio [cicamargoba/VLSI](https://github.com/cicamargoba/VLSI). Él encontró y corrigió DEF-F1 y DEF-F2 en `MappedSPIFlash.v` (commit `b28ff83` de [cicamargoba/femto_UN](https://github.com/cicamargoba/femto_UN), commit `1768059` de VLSI). También describió DEF-R1 y propuso el `nop` en la dirección 0 ([femto_UN/test/README.md](https://github.com/cicamargoba/VLSI/blob/main/femto_UN/test/README.md)).
- Análisis de los defectos del profesor: [tinytapeout/Docs/bugs_MappedSPIFlash.md](https://github.com/cicamargoba/VLSI/blob/main/tinytapeout/Docs/bugs_MappedSPIFlash.md), con sus figuras `spi_flash_*.png` en la misma carpeta.
- Catálogo de defectos DEF-F1, DEF-F2 y DEF-R1: [femto_UN/test/tools/defects.py](https://github.com/cicamargoba/VLSI/blob/main/femto_UN/test/tools/defects.py).
- Firmware `hello_world_femto_UN.S` y el SoC FemtoRV fabricado: repositorio del profesor.

![Lectura observada: 32 SEND + 32 RECEIVE + 1 pulso](img/camargo_femtorv_spi_65_pulses.png)

*Lectura del controlador fabricado: 32 pulsos de envío, 32 de recepción y un pulso 65 sobrante. Figura de Carlos Camargo, `Docs/femtorv_spi_65_pulses.png` del repositorio VLSI.*

- Trabajo de esta carpeta (parámetro `FLASH_OFFSET`, arreglo de la línea 74, banco de prueba con detector y pruebas en la placa): Kevin Vargas. Fuente: repositorio VLSI (fork), rama `fpga`, commit `aecae7a`, tag `femto-spiflash-arreglada`.
