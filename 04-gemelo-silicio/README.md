# 04. Gemelo funcional del chip tt_um_femto en la FPGA

Objetivo: correr en la FPGA Efinix Trion T20 de la placa ECB_T8_T113 el mismo RTL del SoC FemtoRV que se fabricó en TinyTapeout (`tt_um_femto`), sin corregirlo, para reproducir en el banco los defectos del chip.

Resultado: el gemelo reproduce los dos defectos del controlador de la flash SPI (DEF-F1 y DEF-F2). Con el firmware corrido 1 bit por el script `fix_shift.py` del profesor Carlos Camargo, imprime "Hello World from femto UN" limpio a 22.5 MHz (UART a 108 173 baudios), el mismo punto de operación que el profesor reporta como limpio para el chip real.

## 1. Contexto

Un gemelo funcional es una copia del circuito que se comporta igual que el original, incluidos sus errores. Aquí el original es el chip fabricado y la copia corre en la FPGA.

El chip tiene dos defectos conocidos en `MappedSPIFlash.v`, el controlador que lee las instrucciones desde la flash SPI. El profesor los describe en [bugs_MappedSPIFlash.md](https://github.com/cicamargoba/VLSI/blob/main/tinytapeout/Docs/bugs_MappedSPIFlash.md).

| Defecto | Qué pasa |
|---|---|
| DEF-F1 | Se pierde el primer bit del comando SPI. La flash recibe 0x06 (Write Enable) en vez de 0x03 (Read). |
| DEF-F2 | Los datos leídos de la flash llegan corridos 1 bit. |

El profesor compensa DEF-F2 en el firmware. Su script `fix_shift.py` corre todo el binario 1 bit a la derecha antes de grabarlo, para que el corrimiento del hardware lo devuelva a su sitio.

Hay un tercer defecto que no es de la flash. `uart.v` calcula el divisor con división entera (`freq_hz/baud/16`) y recarga el contador con `divisor - 1`. Con `clk_freq = 27 MHz` en `femto.v` el divisor da 14, y cada bit dura 16 × (14 − 1) = 208 ciclos de reloj. Por eso la velocidad real de la UART es siempre `clk / 208`.

## 2. Qué se hizo

### 2.1 Fuentes del RTL

Primero se copiaron los seis archivos del SoC fabricado: `femto.v`, `femtorv32_quark.v`, `MappedSPIFlash.v`, `MappedSPIRAM.v`, `uart.v` y `perip_uart.v`. Cinco son idénticos al RTL enviado a TinyTapeout (repositorio `femto_UN`, commit `f15fccd`).

El único cambio está en `MappedSPIFlash.v`. La FPGA guarda su propio bitstream en la misma flash, desde la dirección 0x000000 hasta la 0x0A0149 (655 690 bytes). La W25Q80 no se borra byte por byte, sino por bloques de 4096 bytes (4 KB). Por eso el firmware se ubica en el siguiente bloque libre, 0x0A1000, y el controlador suma ese desplazamiento a cada dirección. Con `FLASH_OFFSET = 0` el comportamiento es el del silicio.

MappedSPIFlash.v:

```verilog
 parameter [23:0] FLASH_OFFSET = 24'h000000;
...
          cmd_addr     <= {8'h03, FLASH_OFFSET + {2'b00,word_address[19:0], 2'b00}};
```

`fpga_top.v` instancia `tt_um_femto` sin cambios, con el mismo orden de pines de `info.yaml`, y fija el desplazamiento.

fpga_top.v:

```verilog
  defparam tt0.femto0.mapped_spi_flash.FLASH_OFFSET = 24'h0A1000;
```

La primera síntesis falló porque `fpga_top.v` empieza con `` `default_nettype none `` y `femto.v` declara sus puertos sin `wire`. Se agregó `` `default_nettype wire `` al final de `fpga_top.v`. El RTL del silicio no se tocó.

### 2.2 Reloj

El reloj del SoC sale del PLL_BR0, que toma el oscilador de 33.333 MHz del pin 75. La primera configuración buscaba 115 200 baudios exactos (M = 23, C = 32, 23.958 MHz). La configuración final es otra:

| Parámetro | Valor final |
|---|---|
| Referencia | 33.333 MHz, GPIOR_157 (pin 75) |
| M / N / O | 27 / 1 / 1 (VCO = 900 MHz) |
| Divisor de salida C | 40 |
| clk del SoC | 22.5 MHz (periodo 44.444 ns en `gemelo.sdc`) |
| UART | 22.5 MHz / 208 = 108 173 baudios |

La salida `LOCKED` del PLL se llama `pll_locked` y es el reset del SoC. Así el CPU no arranca hasta que el reloj es estable.

![PLL en el Interface Designer](img/s03_pll_final.png)

*Figura 1. PLL_BR0 en el Interface Designer, en su primera configuración (M = 23, C = 32, 23.958 MHz). La versión final usa M = 27 y C = 40.*

### 2.3 Pines

| Señal | Pin FPGA | Dónde se conecta |
|---|---|---|
| `flash_cs_n` / `flash_clk` / `flash_mosi` / `flash_miso` | 31 / 30 / 29 / 28 | U8 (W25Q80) |
| `uart_rx` / `uart_tx` | 142 / 144 | FT2232H canal B por J13, `/dev/ttyUSB1` |
| `led` | 115 | J11-4 |
| `dbg_cs_n` / `dbg_clk` / `dbg_mosi` / `dbg_miso` | 116 / 117 / 118 / 119 | J11-5 / 6 / 7 / 8, analizador D0 a D3 |
| `dbg_tx` | 123 | J11-9, analizador D4 |

Las señales `dbg_*` son copias de las de la flash y de `uart_tx`, sacadas por J11 para conectar el analizador lógico.

Los jumpers de J13 van 1–4 y 3–2. El comentario de `fpga_top.v` dice "1-3 / 2-4"; ese comentario quedó desactualizado y esa posición no funciona.

### 2.4 Firmware y grabación

El firmware es `hello_world_femto_UN.S` del profesor, ensamblado en `hello.bin` (992 bytes). Imprime el mensaje sin parar.

`hello_shifted.bin` es `hello.bin` corrido 1 bit a la derecha con el `fix_shift.py` del profesor:

```
python3 fix_shift.py hello.bin hello_shifted.bin --bits 1 --dir right --fill 0
```

Se comprobó que la salida de ese comando es idéntica byte a byte a `hello_shifted.bin`. La primera instrucción queda así:

| Archivo | Primeros 4 bytes | Instrucción |
|---|---|---|
| `hello.bin` | 37 03 40 00 | `lui t1, 0x400` |
| `hello_shifted.bin` | 1B 81 A0 00 | la misma, corrida 1 bit |

Después, la herramienta "Combine Multiple Image Files" de Efinity une el bitstream (en 0x000000) y el firmware (en 0x0A1000) en un solo `.hex`. El Programmer lo graba en modo SPI Active.

![Combinar imágenes](img/s05_combinar.png)

*Figura 2. Combine Multiple Image Files: `gemelo.hex` (0x000a014a bytes) y `hello.bin` (0x3e0 = 992 bytes).*

![Programación](img/s10_programacion_fixshift.png)

*Figura 3. Efinity Programmer: flash W25Q80 detectada (JEDEC 0xEF4014), 660 448 bytes, "Flash verify successful".*

### 2.5 Tres ajustes de la placa

Antes de llegar al resultado final hubo que corregir tres cosas que no son del RTL.

1. **Pull-up en `flash_miso`.** En el chip, cuando la flash no responde, MISO se lee 0xFF. En el gemelo se leía 0x00. Se activó el `weak pullup` de `flash_miso` en el Interface Designer. Desde entonces el gemelo lee 0xFF como el chip.
2. **Flash dormida.** La opción "Power down flash after programming" de Efinity venía activada. Con ella la FPGA apaga la flash al terminar de configurarse, y MISO solo daba 00 o FF. Se desactivó (`spi_low_power_mode = off` en `gemelo.xml`).
3. **Arranque al encender.** Al encender la placa, CDONE quedaba en 0 y la FPGA no se configuraba. Un pulso en CRESET_N la arranca. Lo da `creset.py` por el canal A del FT2232H.

## 3. Resultados

### 3.1 Prueba 1: DEF-F1 con el firmware original

Se grabó `hello.bin` sin corrimiento, todavía sin pull-up. Todas las tramas salen con el comando 0x06. La dirección pedida es 0x0A1000, pero llega como 14 20 00: 0x030A1000 corrido 1 bit a la izquierda es 0x06142000.

Test_SPI_FAIL_DEF-F1.txt:

```
Samplerate: 24000000
Logic sample count: 10000000
-- primeras 12 tramas (MOSI | MISO)
00	00
06 90 17 28 00 00 00 00	00 00 00 00 00 00 00 00
06 14 20 00 00 00 00 00	00 00 00 00 00 00 00 00
...
-- comando (primer byte MOSI) en todas las tramas
      1 00
   6398 06
```

![Primeros 8 bits, DEF-F1](img/f1_zoom.png)

*Figura 4. Primeros 8 bits de la trama: la flash lee 0000 0110 = 0x06.*

![Trama completa, DEF-F1](img/f1_trama.png)

*Figura 5. Trama completa sin pull-up: 64 pulsos de reloj y MISO en 0.*

El testbench ya lo predecía. La simulación de `MappedSPIFlash.v` dio `MOSI = 06142000 (32 bits), expected 030a1000` (informe, sección 3).

### 3.2 Prueba 2: firmware corrido, sin pull-up

Se grabó `hello_shifted.bin`. El comando siguió saliendo como 0x06 y MISO en 00. Como resultado, `fix_shift.py` corrige los datos (DEF-F2), pero no el comando (DEF-F1), porque el comando lo genera el hardware.

![PulseView con firmware corrido](img/s09_pulseview_fixshift.png)

*Figura 6. PulseView con el firmware corrido y sin pull-up: las tramas siguen empezando por 06.*

### 3.3 Prueba 3: con pull-up, MISO en FF

Con el pull-up activo y la flash todavía dormida, el comando ya sale como 0x03, pero la flash no contesta y MISO queda siempre en FF. La dirección (34 ED 3C) ya no es la del programa, porque el CPU ejecutó lo que leyó (FF) y se fue a otra parte.

Test_SPI_FAIL_DEF-F2.txt:

```
-- primeras 12 tramas (MOSI | MISO)
ED 3C 00 00 00 00	FF FF FF FF FF FF
03 34 ED 3C 00 00 00 00	FF FF FF FF FF FF FF FF
03 34 ED 38 00 00 00 00	FF FF FF FF FF FF FF FF
...
-- comando (primer byte MOSI) en todas las tramas
   6301 03
      1 ED
```

![PulseView con pull-up](img/s11_pulseview_pullup.png)

*Figura 7. PulseView con pull-up: comando 03 34 ED 3C y MISO en FF.*

### 3.4 Arranque con la flash despierta

Con la flash despierta se capturó el arranque completo (`Test_SPI_ARRANQUE_fix_ok.sr`). Las 2 primeras tramas salen con 0x06 y 64 pulsos. Desde la tercera salen con 0x03 y 65 pulsos. En la tercera trama la flash responde 1B 81 A0 00, que es la primera instrucción de `hello_shifted.bin`.

Salida de `sigrok-cli` sobre `Test_SPI_ARRANQUE_fix_ok.sr` (MISO arriba, MOSI abajo):

```
spi-1: FF FF FF FF FF FF FF FF
spi-1: 06 14 20 00 00 00 00 00
spi-1: FF FF FF FF FF FF FF FF
spi-1: 06 14 20 08 00 00 00 00
spi-1: FF FF FF FF 1B 81 A0 00
spi-1: 03 0A 10 00 00 00 00 00
```

![Primeros 8 bits con pull-up](img/f2_zoom.png)

*Figura 8. Primeros 8 bits con pull-up: 0000 0011 = 0x03.*

![Tercera trama del arranque](img/f2_trama.png)

*Figura 9. Tercera trama del arranque: MOSI 03 0A 10 00, MISO 1B 81 A0 00.*

| | Chip (20–21 sep) | Gemelo sin pull-up | Gemelo con pull-up |
|---|---|---|---|
| MISO sin respuesta | FF | 00 | FF |
| Tramas con 0x06 | Las 2 primeras | Todas (6 398) | Las 2 primeras (222 de 6 302 en la captura) |
| Pulsos por trama | 65 | 64 | 65 |

*Tabla tomada del informe, sección 13.*

### 3.5 Hello World: solo a 22.5 MHz

Con el mismo `hello_shifted.bin` se cambió solo el reloj.

| Reloj | Baudios (clk / 208) | Qué salió |
|---|---|---|
| 3 MHz | 14 398 | Letras repetidas |
| 24 MHz | 115 200 | Letras repetidas |
| 22.5 MHz | 108 173 | "Hello World from femto UN" correcto |

A 3 MHz la UART repite la misma letra. Decodificando el canal D4 de `gemelo_hello_fix_shift_ok_uart.sr` a 14 398 baudios salen 594 letras "H" seguidas, y nunca pasa a la "e".

![UART a 3 MHz en PulseView](img/pulseview_d4_3mhz.png)

*Figura 10. PulseView a 3 MHz. D4 es `uart_tx`: la misma H sale una y otra vez.*

![picocom a 3 MHz](img/picocom_3mhz.png)

*Figura 11. picocom con el gemelo a 3 MHz: cada letra sale cientos de veces.*

A 24 MHz el informe registra este patrón en `picocom -b 115200 /dev/ttyUSB1`:

```
H×383 e×594 l×1 l×1 o×383 ␠×594 W×1 o×1 r×383 l×594 d×1 ...
```

A 22.5 MHz el mensaje sale limpio, cada letra una vez.

![Hello World a 22.5 MHz](img/picocom_22p5mhz.png)

*Figura 12. picocom a 108 173 baudios con el gemelo a 22.5 MHz.*

La causa de las letras repetidas no quedó demostrada. El informe la atribuye a la relación entre la fase del reloj SPI y CS#, que solo a 22.5 MHz deja al CPU recibir bien el código corrido. El profesor usa el mismo `fix_shift.py` y en su [README de femtoRV](https://github.com/cicamargoba/VLSI/blob/main/femtoRV/README.md) reporta 22.5 MHz como "Fetch de instrucciones limpio y repetible" para el chip real. Por esa razón el gemelo y el chip coinciden en ese punto de operación.

### 3.6 Compilación

logs/efinity_reportes_22p5mhz.txt (compilación final, 22.5 MHz):

```
Logic Elements: 3949 / 19728 (20.02%)
 Clock Name  Period (ns)  Frequency (MHz)     Edge
    clk         37.276        26.827         (F-R)
      clk              clk             44.444           22.815           (R-R)
```

El SoC ocupa el 20 % de la T20 y cumple tiempos a 22.5 MHz con 22.8 ns de holgura. La Fmax de 26.827 MHz también cubre 24 MHz, así que la falla a 24 MHz no es de tiempos de la FPGA. `logs/efinity_reportes.txt` guarda la compilación anterior a 23.958 MHz (4051 LE, Fmax 29.137 MHz).

## 4. Cómo reproducirlo

### 4.1 Compilar y grabar

1. Abre `proyecto/gemelo.xml` en Efinity 2024.2. Todos los archivos del proyecto deben quedar en la misma carpeta, porque el `.xml` usa rutas relativas.
2. Compila (síntesis, place and route y bitstream). El resultado es `outflow/gemelo.hex`.
3. En el Programmer, abre "Combine Multiple Image Files": `gemelo.hex` en 0x000000 y `hello_shifted.bin` en 0x0A1000.
4. Graba en modo SPI Active con "Generic Board Profile Using FT2232H" y la URL `ftdi://0x0403:0x6010/1`.

También puedes grabar directamente la imagen ya combinada de esta carpeta. Este comando se usó con la misma placa en otra sección del curso; corre después de `source setup.sh` de Efinity:

```
ftdi_program.py -m active -b "Generic Board Profile Using FT2232H" \
  -u ftdi://0x0403:0x6010/1 imagenes_flash/gemelo_hello_fix_shift_ok_22p5MHz_108173.hex
```

### 4.2 Arrancar y ver la UART

1. Pon los jumpers de J13 en 1–4 y 3–2.
2. Si la FPGA no arranca al encender, da el pulso de CRESET_N con el Python de Efinity:

```
<carpeta de Efinity>/bin/python3 -I proyecto/creset.py
```

El script imprime `CDONE OK` cuando la FPGA quedó configurada.

3. Abre la terminal:

```
picocom -b 108173 /dev/ttyUSB1
```

### 4.3 Abrir las capturas en PulseView

Las capturas `.sr` se tomaron a 24 MS/s, 10 M muestras (0.42 s) por captura. Los canales son:

| Canal | Señal | Pin J11 |
|---|---|---|
| D0 | CS# (`dbg_cs_n`) | J11-5 |
| D1 | CLK (`dbg_clk`) | J11-6 |
| D2 | MOSI (`dbg_mosi`) | J11-7 |
| D3 | MISO (`dbg_miso`) | J11-8 |
| D4 | `uart_tx` (`dbg_tx`), solo en la captura de la UART | J11-9 |

Pasos:

1. Abre PulseView y carga el `.sr` con el botón Open.
2. Agrega el decodificador SPI (botón de decodificadores, busca "SPI").
3. Configúralo como en la figura 13: CLK = D1, MISO = D3, MOSI = D2, CS# = D0, CS# polarity = active-low, Clock polarity = 0, Clock phase = 0, Bit order = msb-first, Word size = 8.
4. Para la UART, agrega el decodificador UART con RX = D4 y la velocidad de esa captura (14 398 baudios, porque se tomó a 3 MHz).

`capturas/decodificador_spi.pvs` es la sesión de PulseView con el decodificador SPI ya asignado. Después de cargar el `.sr`, cárgala con la opción "Restore Session Setup" del menú del botón Open.

![Decodificador SPI](img/s08_decodificador.png)

*Figura 13. Ajustes del decodificador SPI en PulseView.*

El mismo decodificado se obtiene por línea de comandos:

```
sigrok-cli -i capturas/Test_SPI_ARRANQUE_fix_ok.sr \
  -P spi:clk=D1:miso=D3:mosi=D2:cs=D0:cs_polarity=active-low:cpol=0:cpha=0:bitorder=msb-first:wordsize=8 \
  -A spi=mosi-transfer:miso-transfer

sigrok-cli -i capturas/gemelo_hello_fix_shift_ok_uart.sr \
  -P uart:rx=D4:baudrate=14398:format=ascii -A uart=rx-data
```

## 5. Archivos de esta carpeta

| Ruta | Contenido |
|---|---|
| `proyecto/femto.v`, `femtorv32_quark.v`, `MappedSPIRAM.v`, `uart.v`, `perip_uart.v` | RTL fabricado, sin cambios |
| `proyecto/MappedSPIFlash.v` | RTL fabricado más el parámetro `FLASH_OFFSET` |
| `proyecto/fpga_top.v` | Top de la placa: instancia `tt_um_femto`, salidas `dbg_*`, `FLASH_OFFSET = 0x0A1000` |
| `proyecto/gemelo.xml` | Proyecto de Efinity (flash power-down desactivado) |
| `proyecto/gemelo.peri.xml` | Interface Designer: PLL 22.5 MHz, pines, pull-up en `flash_miso` |
| `proyecto/gemelo.sdc` | Restricción de reloj, periodo 44.444 ns |
| `proyecto/hello.bin` | Firmware `hello_world_femto_UN.S` sin corrimiento (992 bytes) |
| `proyecto/hello_shifted.bin` | El mismo firmware corrido 1 bit con `fix_shift.py` |
| `proyecto/creset.py` | Pulso de CRESET_N por el FT2232H |
| `imagenes_flash/gemelo_hello_fix_shift_ok_22p5MHz_108173.hex` | Imagen completa de la flash: bitstream a 22.5 MHz más `hello_shifted.bin` en 0x0A1000 |
| `capturas/Test_SPI_FAIL_DEF-F1.sr` | Prueba 1: comando 0x06, MISO en 00 |
| `capturas/Test_SPI_FAIL_DEF-F2.sr` | Prueba 3: comando 0x03, MISO siempre FF |
| `capturas/Test_SPI_ARRANQUE_fix_ok.sr` | Arranque con pull-up y flash despierta |
| `capturas/gemelo_hello_fix_shift_ok_uart.sr` | Bus SPI más `uart_tx` en D4, gemelo a 3 MHz |
| `capturas/decodificador_spi.pvs` | Sesión de PulseView con el decodificador SPI |
| `logs/Test_SPI_FAIL_DEF-F1.txt`, `Test_SPI_FAIL_DEF-F2.txt` | Resumen de tramas decodificadas de cada captura |
| `logs/efinity_reportes.txt` | Recursos y tiempos de la compilación a 23.958 MHz |
| `logs/efinity_reportes_22p5mhz.txt` | Recursos y tiempos de la compilación final a 22.5 MHz |
| `informe/informe_gemelo_fpga.pdf` | Bitácora completa del gemelo (22–23 nov 2026) |
| `img/` | Figuras de este README |

## 6. Limitaciones

- La causa de las letras repetidas a 3 MHz y 24 MHz no quedó demostrada. Solo se sabe que a 22.5 MHz el mensaje sale limpio.
- No hay una captura del bus SPI a 22.5 MHz; las capturas `.sr` se tomaron a 3 MHz.
- No se documentó una prueba de `hello.bin` sin corrimiento con el pull-up activo y la flash despierta.
- La variante `fix_shift.py --loads-only` (v2) falló: sale "HeloGoldfbm emo N". Se descartó.

## 7. Créditos y referencias

- Prof. Carlos Camargo, repositorio [cicamargoba/VLSI](https://github.com/cicamargoba/VLSI):
  - [bugs_MappedSPIFlash.md](https://github.com/cicamargoba/VLSI/blob/main/tinytapeout/Docs/bugs_MappedSPIFlash.md): análisis de los defectos del controlador de la flash.
  - [fix_shift.py](https://github.com/cicamargoba/VLSI/blob/main/tinytapeout/firmware/asm/fix_shift.py): el corrimiento de 1 bit del firmware que hace funcionar el chip y el gemelo.
  - [hello_world_femto_UN.S](https://github.com/cicamargoba/VLSI/blob/main/tinytapeout/firmware/asm/hello_world_femto_UN.S): el firmware de prueba.
  - [femtoRV/README.md](https://github.com/cicamargoba/VLSI/blob/main/femtoRV/README.md): puntos de operación validados del chip, incluido 22.5 MHz.
- El RTL del SoC es el enviado a TinyTapeout por el grupo del curso (`tt_um_femto`).
- El trabajo de esta sección quedó en el fork del curso, rama `fpga`, commit `f050339`, tag `gemelo-hello-22p5mhz`.
