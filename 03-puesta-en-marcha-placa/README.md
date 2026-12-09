# 03. Puesta en marcha de la placa ECB_T8_T113 V0.2

**Objetivo:** dejar lista la placa ECB_T8_T113 V0.2 (FPGA Efinix Trion T20Q144 y procesador Allwinner T113-S3) para correr después el SoC FemtoRV sobre la FPGA.

**Resultado (2026-10-07):** todas las fuentes de alimentación dieron valores correctos, se encontró y se reemplazó el oscilador X2 de 33.333 MHz, que estaba dañado, y un primer diseño (blinky) quedó funcionando en la FPGA.

## 1. Contexto

La placa ECB_T8_T113 tiene dos mundos separados en la misma tarjeta. De un lado está la FPGA U2, una Efinix Trion T20Q144C3 de unos 19 700 elementos lógicos. Del otro lado está el procesador Allwinner T113-S3. En este proyecto solo se usa el lado de la FPGA.

La placa física corresponde a la revisión `2e7ea76` (2024-02-19) del repositorio de hardware. Esa es la única revisión sin el pulsador SW2. Los datos de conexiones de este documento se tomaron del netlist y del BOM de KiCad, no de los símbolos del esquemático, porque varios símbolos tienen nombres equivocados (ver la sección 7).

Un "blinky" es el diseño más simple posible en una FPGA: un contador que cambia el estado de un pin cada cierto número de ciclos de reloj. Sirve para comprobar de una vez la alimentación, el reloj, la programación y un pin de salida.

![Render 3D de la placa ECB_T8_T113 V0.2](img/placa_render.png)

*Render 3D de la placa tomado del repositorio de hardware (archivo `ECB_T8_A113.png`, revisión `23dee3f`, 2024-09-14). Es un render, no una foto, y corresponde a una revisión posterior a la placa física. U2 es la FPGA, X2 el oscilador, U8 la flash de configuración, U5 la PSRAM y J13 el puente de la UART.*

## 2. Qué se hizo

1. **Medición de las fuentes.** Primero se midieron con multímetro todas las salidas de los reguladores U3 y U4 antes de programar nada.
2. **Diseño del blinky.** Luego se escribió `blinky.v`, un contador que invierte la salida `led` cada 66 666 666 ciclos. Con un reloj de 33.333 MHz eso equivale a 2 s en cada nivel, suficiente para verlo con un multímetro.
3. **Simulación.** El banco de pruebas `blinky_tb.v` revisa ciclo por ciclo que `led` cambie exactamente cada `TOGGLE_CYCLES` ciclos (se usa 5 en simulación).
4. **Proyecto Efinity.** Se creó el proyecto `blinky.xml` con un PLL y dos pines (sección 3.3).
5. **Programación.** El bitstream se grabó en la flash U8 con Efinity Programmer (sección 3.5).
6. **Falla y diagnóstico.** El diseño configuró la FPGA, pero `led` se quedó fijo en 0. Al medir el pin 75 (entrada de reloj), el multímetro marcó 3.11 V en DC. Por esa razón se concluyó que el oscilador X2 no oscilaba (ver la sección 6).
7. **Reparación.** Se reemplazó X2. Como resultado, el blinky funcionó con el flujo normal de Efinity (programar y listo), sin pasos adicionales.

## 3. Datos de la placa

### 3.1 Árbol de alimentación

La entrada `VCCIN` es de 5 V. El VBUS de los conectores USB-C J2 (HOST), J3 (OTG), J7 (DEBUG, FT2232H) y el pin 13 de J10 están unidos directamente, sin diodos. Por eso la placa se debe alimentar desde una sola fuente a la vez.

Los reguladores RY1303 tienen una referencia de realimentación de 0.6 V. La tensión de salida esperada se calcula con el divisor de cada canal:

```
                  R_arriba
Vout = 0.6 V · ( 1 + ──────── )
                  R_abajo
```

| Regulador / canal | Riel | Divisor | Tensión esperada | Qué alimenta |
|---|---|---|---|---|
| U3 CH1 (EN1 siempre activo) | `3V3_FPGA` | 680k / 150k | 3.32 V | VCCIO de la FPGA, flash, PSRAM. LED rojo DS3 |
| U3 CH2 (EN desde 3V3_FPGA) | `VCC-3V3_EXT` | 680k / 150k | 3.32 V | J11 pin 2, J12 pin 27 |
| U3 CH3 (EN desde divisor de 3V3_FPGA) | `+1V2` | 150k / 150k | 1.2 V | Núcleo de la FPGA (arranca después de 3V3) |
| U4 | `VCC3V3` | — | 3.3 V | Lado T113 |
| U4 | `VCC-DRAM` | 300k / 150k | 1.8 V | DRAM del T113 |
| U4 | `VCC-CORE` | 75k / 150k | 0.9 V | Núcleo del T113 |
| U7 XC6206 | `+1V8` | — | 1.8 V | AVCC/HPVCC del T113 |

### 3.2 Medición de las fuentes (2026-10-07)

| Riel | Resultado |
|---|---|
| `VCC-3V3_EXT` | 3.41 V (+2.7 % sobre 3.32 V, dentro de ±5 %) |
| Resto de rieles | Correctos (dentro de tolerancia) |

`VCC-3V3_EXT` es el único riel que quedó registrado con su valor. Este riel no tiene carga en la placa, solo va a los conectores. Por esa razón, la causa probable de que esté un poco alto es la regulación en modo PFM (modo de ahorro con carga muy baja) del RY1303.

### 3.3 Reloj y PLL

El oscilador X2 (KC2520K33.3333) entrega 33.333 MHz al pin 75 (`GPIOR_157_PLLIN`) de la FPGA. Ese pin también sale por J12 pin 2. El pin 75 solo puede alimentar al PLL `PLL_BR0`.

Un PLL (lazo de enganche de fase) toma el reloj de entrada, lo multiplica hasta una frecuencia interna alta (VCO) y luego la divide para obtener la salida deseada. La salida `locked` indica que el PLL ya está estable; en el blinky esa señal se usa como reset (`rst_n`).

| Parámetro | Valor en `blinky.peri.xml` |
|---|---|
| PLL | `PLL_BR0` (`pll_inst1`) |
| Reloj de referencia | Externo, 33.3333 MHz (`clk_ref`, GPIOR_157) |
| Pre-divisor N | 1 |
| Multiplicador M | 30 |
| Post-divisor O | 1 |
| VCO | 33.333 MHz × 30 = 1000 MHz |
| Divisor de salida | 30 → `clk` = 33.333 MHz |
| `locked` | `rst_n` |

Los límites del PLL de la Trion (tomados de `autocalc.py` de Efinity) son: VCO entre 500 y 1600 MHz, PFD entre 10 y 100 MHz, M de 1 a 255, N de 1 a 15, post-divisor en {1, 2, 4, 8} y divisor de salida de 1 a 256.

### 3.4 Pines usados por el blinky y conectores

La FPGA no tiene LED de usuario (DS3 es solo el LED de alimentación de 3V3_FPGA). Por eso la salida `led` se sacó por un pin de propósito general del conector J11, y se mide con multímetro.

| Señal | Pin FPGA | Recurso | Conector |
|---|---|---|---|
| `clk_ref` | 75 | `GPIOR_157` (PLLIN) | J12 pin 2 |
| `led` | 115 | `GPIOR_82` | J11 pin 4 (GND en J11 pin 1) |

La serigrafía de la placa marca cada pin de los conectores con su número de pin de la FPGA (`P115`, `P75`, ...).

**J11 (2x10, abajo a la izquierda; pines impares en la fila inferior, pin 1 = GND a la izquierda):**

| Pin J11 | Pin FPGA | Pin J11 | Pin FPGA |
|---|---|---|---|
| 1 | GND | 2 | VCC-3V3_EXT |
| 3 | NC | 4 | 115 |
| 5 | 116 | 6 | 117 |
| 7 | 118 | 8 | 119 |
| 9 | 123 | 10 | 124 |
| 11 | 131 | 12 | 132 |
| 13 | 134 | 14 | 135 |
| 15 | 136 (NSTATUS) | 16 | 137 (CBSEL0) |
| 17 | 138 (CBSEL1) | 18 | 139 |
| 19 | 140 | 20 | 141 |

**J12 (2x14, borde izquierdo):**

| Pin J12 | Pin FPGA | Pin J12 | Pin FPGA |
|---|---|---|---|
| 1 | 74 (TEST_N) | 2 | 75 (PLLIN, oscilador) |
| 3 | 76 | 4 | 77 |
| 5 | 78 | 6 | 79 |
| 7 | 80 | 8 | 81 |
| 9 | 82 | 10 | 83 |
| 11 | 84 | 12 | 86 |
| 13 | 87 | 14 | 89 |
| 15 | 90 | 16 | 92 |
| 17 | 93 | 18 | 97 |
| 19 | 98 | 20 | 99 |
| 21 | 100 | 22 | 101 |
| 23 | 102 | 24 | 103 |
| 25 | 105 | 26 | 106 |
| 27 | VCC-3V3_EXT | 28 | GND |

Otros pines de configuración: `CRESET_N` pin 35, `CDONE` pin 34, `TEST_N` pin 74.

### 3.5 Programación: FT2232H canal A y flash U8

El FT2232H (U14) es un puente USB con dos canales. El canal A programa la flash por SPI y el canal B es una UART. Los pines JTAG de la FPGA solo tienen resistencias y no llegan al FT2232H. Por eso la FPGA siempre se programa grabando la flash SPI, y la FPGA lee su configuración de ahí al arrancar (modo SPI activo).

| Pin FPGA | Función | Red | Pin U8 (W25Q80DL, 1 MB) |
|---|---|---|---|
| 31 | `GPIOL_00_SS_N` | `T8_SS` | /CS |
| 30 | `GPIOL_01_CCK` | `T8_CLK` | CLK |
| 29 | `GPIOL_08_CDI0` | `T8_MOSI` | DI |
| 28 | `GPIOL_09_CDI1` | `T8_MISO` | DO |

| FT2232H canal A | Función |
|---|---|
| ADBUS0 | SCK |
| ADBUS1 | MOSI |
| ADBUS2 | MISO |
| ADBUS3 | SS |
| ADBUS4 | CRESET |
| ADBUS5 | CDONE |
| ADBUS6 | HOLD |
| ADBUS7 | OE del buffer U6 (`FT_SPI_ENA`) |

El FT2232H llega a la flash a través de un buffer SN74LV244A (U6). Ese buffer se habilita con `FT_SPI_ENA` en nivel bajo. Si un diseño de usuario va a manejar la flash, `FT_SPI_ENA` debe estar en alto (buffer en alta impedancia) para evitar choque de señales en el bus. Los pines `/WP` (R37) y `/HOLD` (R14) de la flash tienen pull-up a 3V3_FPGA.

| Parámetro de Efinity Programmer | Valor |
|---|---|
| Perfil | Generic Board Profile Using FT2232H |
| Modo | SPI Active |
| Dispositivo USB | `ftdi://0x0403:0x6010/1` |
| Flash detectada | JEDEC `0xEF4014` (W25Q80, 1024 KiB) |
| Velocidad | 6 MHz |
| Borrar + escribir + verificar (blinky) | unos 8 s |

En Linux, el FT2232H (`0403:6010`) se puede usar sin root gracias a la regla udev `69-libftdi.rules`.

### 3.6 Mapa de la flash

El bitstream de la FPGA empieza en la dirección 0 de la flash. El archivo `blinky.hex` tiene un byte por línea y 655 690 líneas, así que el bitstream ocupa desde 0x000000 hasta 0x0A0149 (655 690 bytes).

La W25Q80 no se borra byte por byte, sino por sectores de 4096 bytes (4 KB). Entonces el primer sector libre después del bitstream empieza en 0x0A1000.

| Región | Desde | Hasta | Tamaño |
|---|---|---|---|
| Bitstream T20 | 0x000000 | 0x0A0149 | 655 690 bytes |
| Relleno hasta el siguiente sector | 0x0A014A | 0x0A0FFF | 3766 bytes |
| Libre para firmware | 0x0A1000 | 0x0FFFFF | 389 120 bytes (unos 380 KB) |

Esta dirección 0x0A1000 es la que se usa más adelante para guardar el firmware del FemtoRV.

### 3.7 UART hacia el PC (canal B)

El canal B del FT2232H llega al conector J13 (2x3, serigrafía "FPGA CPU"). Este canal aparece en el PC como `/dev/ttyUSB1`. No se usó en el blinky, pero se deja aquí porque es parte de la placa.

| Pin J13 | Señal |
|---|---|
| 1 | `T8_DBG_RX` → FPGA pin 142 (`GPIOL_66`) |
| 2 | `T8_DBG_TX` → FPGA pin 144 (`GPIOL_64`) |
| 3 | `FT_TX` |
| 4 | `FT_RX` |
| 5 | `CPU_RX` (T113 PE3) |
| 6 | `CPU_TX` (T113 PE2) |

Los puentes van **1–4 y 3–2**. Así lo indicó el profesor Carlos Camargo y se confirmó en el banco el 2026-11-23. La conexión 1–3 / 2–4, que se deduce de los nombres de las redes, no funciona; los nombres `FT_TX`/`FT_RX` en este punto no son confiables.

## 4. Resultados

### 4.1 Simulación del blinky

Comando ejecutado con Icarus Verilog 12.0 (ver la sección 5). Salida copiada en `sim/blinky_tb.log`:

```
PASS
blinky_tb.v:45: $finish called at 676000 (1ps)
```

### 4.2 Recursos usados

`reportes/blinky.res.csv`:

```
Module	         FFs	        ADDs	        LUTs	      RAMs	 DSP/MULTs
blinky:blinky  	     27(27)	     25(25)	     23(23)	     0(0)	     0(0)	
```

El contador de 26 bits más el registro `led` dan los 27 flip-flops.

### 4.3 Tiempos

`reportes/blinky.timing_resumen.rpt`:

```
User target constrained clocks
 Clock Name  Period (ns)  Frequency (MHz)   Waveform      Targets
    clk         1.000        1000.000     {0.000 0.500}    {clk}

Maximum possible analyzed clocks frequency
 Clock Name  Period (ns)  Frequency (MHz)     Edge
    clk         6.041        165.536         (R-R)
```

Este reporte se generó sin archivo SDC en el proyecto (`SDC Filename: Not Specified`). Sin SDC, Efinity analiza todo reloj a 1000 MHz, así que la holgura negativa de -5.041 ns no tiene significado. Lo que importa es la frecuencia máxima: 165.536 MHz, muy por encima de los 33.333 MHz reales. Después se escribió `blinky.sdc` con el periodo correcto de 30 ns, pero todavía no está agregado al proyecto.

### 4.4 Bitstream

`reportes/blinky.pgm.out` (extracto):

```
INFO     : Generating HEX programming file for device "T20Q144", family "Trion"
INFO     : 	spi_low_power_mode                       = on
INFO     : 	oscillator_clock_divider                 = DIV8
INFO     : 	io_weak_pullup                           = on
INFO     : 	enable_remote_update                     = off
INFO     : 	release_tri_then_reset                   = on
```

### 4.5 En la placa

Después de reemplazar X2, el blinky funcionó: `led` (J11 pin 4) alterna entre 0 y 1 según lo diseñado (2 s por nivel). No se guardó registro de la medición. Antes del cambio, el pin se quedaba en 0 y el pin 75 marcaba 3.11 V en DC.

## 5. Cómo reproducirlo

Simulación (desde esta carpeta):

```sh
cd rtl
iverilog -g2012 -o blinky_tb.vvp blinky_tb.v blinky.v
vvp blinky_tb.vvp
```

Síntesis y programación:

1. Copiar `rtl/blinky.v` junto a los archivos de `efinity/` en una misma carpeta (el proyecto usa rutas relativas).
2. Abrir `blinky.xml` en Efinity 2024.2 y compilar.
3. En Efinity Programmer, usar los parámetros de la tabla de la sección 3.5 y grabar `outflow/blinky.hex`.
4. Medir con multímetro entre J11 pin 4 y J11 pin 1 (GND). El valor debe cambiar entre 0 V y unos 3.3 V cada 2 s.

Nota: Efinity es una compilación para Ubuntu. En Linux distintos puede requerir librerías de compatibilidad (en esta máquina faltaban `libbz2.so.1.0` y `libjpeg.so.8` para el Interface Designer).

## 6. Lecciones

**Regla de depuración: un reloj que funciona marca cerca de VCC/2 en un multímetro en DC.**

Un multímetro en DC no sigue una señal de 33 MHz; muestra su promedio. Un reloj cuadrado con ciclo útil del 50 % entre 0 V y 3.3 V tiene un promedio cercano a 1.6 V.

| Lectura DC en el pin de reloj | Qué significa |
|---|---|
| Cerca de VCC/2 (unos 1.6 V) | El oscilador está oscilando |
| Cerca de VCC (3.11 V en este caso) | Salida pegada en alto: el oscilador no oscila |
| Cerca de 0 V | Salida pegada en bajo o sin alimentación |

Por esa razón, cuando un diseño "no hace nada", lo primero es medir el pin del reloj. En este caso esa sola medición llevó al oscilador dañado.

Otras lecciones del mismo día:

- Dejar vacío el campo "Reset Pin Name" del PLL funciona bien. No fue la causa de la falla.
- Efinity Programmer arranca la FPGA correctamente después de grabar la flash. No hace falta un paso adicional.
- Sin SDC, los números de holgura de Efinity no tienen sentido (sección 4.3). Hay que agregar siempre el SDC al proyecto.

## 7. Observaciones de hardware

Ninguna de estas observaciones causó fallas, pero son candidatas para una próxima revisión de la placa:

- `FT_SPI_ENA` no tiene resistencia de pull.
- `CDONE` no tiene pull-up externo y `CSI` (pin 32) no está conectado. La nota de aplicación AN006 de Efinix pide pull-ups externos en ambos; durante la configuración están activos los pull-ups internos débiles.
- El símbolo de la FPGA se llama `T8Q144xx`, pero la pieza del BOM es T20Q144C3.
- U8 usa el símbolo `W25X20CLSN` con valor `W25Q80DLSNIG`; su descripción y datasheet todavía describen la W25X20CL de 2 Mbit.
- Una nota de "100 MHz" en `fpga.kicad_sch` no coincide con el oscilador real de 33.333 MHz.
- U6 es realmente un SN74LV244A.

## 8. Archivos de esta carpeta

| Archivo | Descripción |
|---|---|
| `rtl/blinky.v` | Diseño: contador que invierte `led` cada `TOGGLE_CYCLES` ciclos |
| `rtl/blinky_tb.v` | Banco de pruebas autoverificable (imprime `PASS` o `FAIL`) |
| `efinity/blinky.xml` | Proyecto de Efinity 2024.2 (T20Q144) |
| `efinity/blinky.peri.xml` | Interface Designer: PLL_BR0 y pines `clk_ref`, `led` |
| `efinity/blinky.sdc` | Restricción de reloj de 30 ns (aún no agregada al proyecto) |
| `reportes/blinky.res.csv` | Uso de recursos |
| `reportes/blinky.pt_timing.rpt` | Reporte de tiempos del Interface Designer (PLL y GPIO) |
| `reportes/blinky.timing_resumen.rpt` | Primeras 60 líneas de `blinky.timing.rpt` (resumen de frecuencias) |
| `reportes/blinky.pgm.out` | Registro del generador de bitstream (rutas absolutas reemplazadas por `<fpga_blinky>`) |
| `sim/blinky_tb.log` | Salida real de la simulación con Icarus Verilog 12.0 |
| `img/placa_render.png` | Render 3D de la placa (repositorio de hardware, revisión `23dee3f`) |

## 9. Limitaciones

- Solo quedó registrado el valor numérico de `VCC-3V3_EXT` (3.41 V). Los demás rieles se anotaron como correctos sin guardar el valor medido.
- No hay foto de la placa física ni captura del multímetro; la imagen es un render de una revisión posterior a la placa física (`2e7ea76`).
- El bitstream (`.hex`, `.bit`) no se incluye; se regenera compilando el proyecto.

## 10. Créditos y referencias

- Prof. Carlos Camargo, repositorio del curso: https://github.com/cicamargoba/VLSI
- Prof. Carlos Camargo: conexión correcta de los puentes de J13 (1–4 y 3–2).
- Efinix, AN 006 (configuración de FPGAs Trion) y documentación de Efinity 2024.2.
