# 06. PSRAM SPI funcionando con el `MappedSPIRAM` de Nicolás Hinestroza

**Objetivo.** Usar la PSRAM APS6404L de la placa como memoria de datos del SoC: escribir un texto en ella y leerlo de vuelta.

**Resultado (2026-12-01).** El SoC escribe "Hello World" en la PSRAM con 3 instrucciones `sw`, lo lee con `lw` y lo imprime por la UART a 22,5 MHz. En la captura del analizador lógico hay 3 escrituras y 368 lecturas, todas con el dato correcto.

## 1. Contexto

El SoC FemtoRV ve la memoria por direcciones. El decodificador de `femto.v` mira los 16 bits altos de la dirección y activa una sola señal de selección (`cs`):

| Rango | `cs` | Dispositivo |
|---|---|---|
| `0x0000_xxxx` | `cs[0]` | flash SPI (código, solo lectura) |
| `0x0001_xxxx` | `cs[6]` | RAM SPI (datos) |
| `0x0040_xxxx` | `cs[5]` | UART |

En la placa, la RAM SPI es la U5, una PSRAM APS6404L. En modo SPI acepta el comando `0x03` para leer y `0x02` para escribir, cada uno seguido de 3 bytes de dirección. A diferencia de una flash, no pide habilitar la escritura antes (no usa `WREN`).

## 2. Qué se hizo

1. Primero, se tomó el controlador `MappedSPIRAM.v` de Nicolás Hinestroza. Es el mismo que está en `femto_UN/src` del repositorio del profesor (commit `4ea193b`). Envía `02` o `03`, 3 bytes de dirección y 32 bits de dato: 64 pulsos de reloj por trama.
2. Luego, en `fpga_top.v` se cambiaron las salidas de depuración del conector J11 para que copien el bus de la PSRAM en vez del de la flash. Así el analizador lógico ve el tráfico de la RAM.
3. Después se corrió el firmware `test_ram_load.S`, también de Nicolás. Escribe 3 palabras en `0x0001_0000`, las lee con `lw` y saca los bytes por la UART.
4. Finalmente, se hizo `test_ram_load_pausa.S`: la misma prueba, pero con una espera de cerca de 1 s y un salto de línea después del texto.

test_ram_load.S:
```asm
    lui   t0, 0x10             # t0 = 0x00010000 (Base RAM SPI)
    li    t3, 0x6C6C6548        # "Hell" en little-endian
    sw    t3, 0(t0)
    li    t3, 0x6F57206F        # "o Wo"
    sw    t3, 4(t0)
    li    t3, 0x00646C72        # "rld\0"
    sw    t3, 8(t0)
```

Una aclaración: el controlador escribe siempre la palabra completa de 32 bits. Por esa razón el firmware solo usa `sw`; un `sb` o `sh` dañaría los bytes vecinos.

## 3. Resultados

### 3.1 Bus SPI de la PSRAM

La captura `captures/test_mapped_spi_ram.sr` (24 MS/s; D0 CS#, D1 SCK, D2 MOSI, D3 MISO) se decodificó con sigrok-cli. Tiene 371 tramas: 3 escrituras (`02`) y 368 lecturas (`03`).

Las tres escrituras, tal como salen por MOSI:
```
02 00 00 00 6C 6C 65 48
02 00 00 04 6F 57 20 6F
02 00 00 08 00 64 6C 72
```

Cada lectura devuelve por MISO lo que se escribió en esa dirección:

| Dirección | Dato leído (MISO) | Veces |
|---|---|---|
| `00 00 00` | `6C 6C 65 48` ("Hell") | 123 |
| `00 00 04` | `6F 57 20 6F` ("o Wo") | 123 |
| `00 00 08` | `00 64 6C 72` ("rld") | 122 |

Como resultado, las 368 lecturas coinciden con lo escrito. Esto también confirma que la PSRAM acepta las escrituras sin `WREN`.

### 3.2 UART

En picocom a 108 173 baudios, `test_ram_load.S` imprime "Hello World" sin parar; se leyeron 453 repeticiones seguidas, todas exactas. Con `test_ram_load_pausa.S` sale una línea por segundo; entre líneas se midieron de 1,00 a 1,01 s.

## 4. Cómo reproducirlo

1. Abrir `fpga_femto.xml` en Efinity 2024.2 y compilar.
2. Grabar la imagen de `imagenes_flash/`, que ya trae el bitstream y el firmware en `0x0A1000`. Con la consola:
   ```
   source <efinity>/bin/setup.sh
   python3 <efinity>/pgm/bin/efx_pgm/ftdi_program.py -m active -b "Generic Board Profile Using FT2232H" -u ftdi://0x0403:0x6010/1 imagenes_flash/femto_test_ram_load_pausa_22p5MHz_108173.hex
   ```
3. Ver la UART: `picocom -b 108173 /dev/ttyUSB1`.
4. Decodificar la captura:
   ```
   sigrok-cli -i captures/test_mapped_spi_ram.sr -P spi:clk=D1:miso=D3:mosi=D2:cs=D0:cs_polarity=active-low -A spi=mosi-transfer:miso-transfer
   ```

## 5. Archivos de esta carpeta

| Archivo | Qué es |
|---|---|
| `MappedSPIRAM.v` | controlador de la PSRAM (Nicolás Hinestroza) |
| `MappedSPIFlash.v` | controlador de la flash corregido (sección 05) |
| `femto.v`, `femtorv32_quark.v`, `perip_uart.v`, `uart.v` | SoC fabricado |
| `fpga_top.v` | adaptación a la placa; depuración en J11 = bus de la PSRAM |
| `fpga_femto.xml`, `.peri.xml`, `.sdc` | proyecto de Efinity (22,5 MHz) |
| `test_ram_load.S`, `test_ram_load_pausa.S` y sus `.bin` | firmware de prueba |
| `captures/test_mapped_spi_ram.sr` | captura del analizador lógico |
| `imagenes_flash/*.hex` | imagen completa de la flash para grabar |
| `creset.py` | pulso de `CRESET_N` por el FT2232H |

## 6. Limitaciones

- No se guardó la salida de picocom en un archivo; los conteos de la UART vienen de la sesión de prueba.
- El controlador no respeta `mem_wmask`, así que `sb` y `sh` no funcionan sobre la PSRAM.

## 7. Créditos

- Nicolás Hinestroza: `MappedSPIRAM.v` y `test_ram_load.S`.
- Prof. Carlos Camargo: el SoC y el repositorio [cicamargoba/VLSI](https://github.com/cicamargoba/VLSI).
