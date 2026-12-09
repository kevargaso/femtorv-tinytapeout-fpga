# 07. Prueba de la F-RAM FM25V02 en lugar de la PSRAM

**Objetivo.** Reemplazar la PSRAM U5 por una F-RAM FM25V02, la memoria que se usa en el curso, y manejarla con el controlador de María Paula.

**Resultado (2026-11-23 a 2026-12-01).** El chip no respondió: se dañó por descarga electrostática. Las tramas SPI salen bien de la FPGA y llegan a las patas del chip, pero la salida de datos SO (pata 2) nunca se mueve. Por esa razón se volvió a la PSRAM (sección 06).

## 1. Contexto

La FM25V02 es una memoria ferroeléctrica (F-RAM) de 256 Kbit con bus SPI. Frente a la PSRAM tiene tres diferencias que obligan a cambiar el controlador:

| Punto | PSRAM APS6404L | F-RAM FM25V02 |
|---|---|---|
| Bytes de dirección | 3 | 2 |
| Antes de escribir | nada | `WREN` (`0x06`) antes de cada `WRITE`; el permiso se borra al subir CS# |
| Pines extra | no | `HOLD#` y `WP#`, que deben estar en alto |

Además, el comando `RDID` (`0x9F`) devuelve un identificador fijo. Según la hoja de datos, son seis bytes `7F` seguidos de `C2 22 08`. Ese comando sirve para saber si el chip responde sin depender de lo que tenga guardado.

## 2. Qué se hizo

1. Primero, se probó el controlador de María Paula tal como lo compartió (`MappedSPIRAM_mariapaula_original.v`, 2 bytes de dirección).
2. Luego se le agregó el `WREN` antes de cada escritura (`MappedSPIRAM_mariapaula_wren.v`). En simulación sale `06`, sube CS#, y después `02` + dirección + dato.
3. Para diagnosticar se hizo una variante que, en vez de leer, envía `9F` (`MappedSPIRAM_mariapaula_wren_prueba_rdid_9F.v`).
4. En el top (`fpga_top_hold_wp_en_alto.v`) se forzaron `HOLD#` (pin 114) y `WP#` (pin 109) a 1. En los pines (`fpga_femto_hold_wp_pulldown_miso.peri.xml`) se puso una resistencia de pull-down en MISO (pin 110). Así, si el chip no maneja la línea, se lee 0 y no un valor flotante.
5. Finalmente, se revisó el hardware: 3,3 V en el chip, orientación correcta, pines repasados con cautín, y el analizador conectado directo a las patas del chip.

## 3. Resultados

Las capturas están en `capturas/` (sigrok, 24 MS/s; D0 CS#, D1 SCK, D2 MOSI, D3 MISO). Se decodificaron con sigrok-cli.

### 3.1 Las tramas salen bien

Con la FPGA manejando la F-RAM, en el bus aparecen el `WREN`, las escrituras con 2 bytes de dirección y el `RDID`. Extracto de `femto_test_rdid_fram_hold_22p5MHz_108173.sr` (MOSI):
```
06
02 00 10 6F 20 57 6F
02 00 20 72 6C 64 00
9F 00 00 00 00 00 00      (2626 veces)
```

### 3.2 El chip no contesta

En las 2626 tramas `9F` de esa captura, MISO devuelve `00 00 00 00 00 00 00`. Se esperaba `7F 7F 7F 7F 7F 7F C2 22 08`.

Con el analizador directo en las patas del chip (`conexion_directa_fram.sr`) pasa lo mismo:

| MISO durante `9F` | Veces |
|---|---|
| `00 00 00 00 00 00 00` | 2196 |
| `80 00 00 00 00 00 00` | 430 |

En las 430 tramas restantes solo cambia el primer bit, y tampoco se parecen al identificador. Después de repasar los pines (`rdid_despues_de_repasar_pines.sr`) se repite: 1051 tramas `9F` y MISO siempre en 0.

Como resultado, CS#, SCK y el `9F` llegan al chip, pero la pata SO no se mueve. Con el pull-down en MISO, eso se lee como 0.

### 3.3 Capturas previas, sin pull-down

Antes del pull-down, en `test_mappedspiram_maria_paula.sr` y `test_mariapaula_mappedspiram_modified_v2.sr`, MISO leía siempre `FF`. Es lo que se lee cuando la línea queda en alto, sin nadie que la maneje.

## 4. Conclusión

Todo lo que depende de la FPGA y del controlador quedó comprobado: comandos, direcciones, `WREN`, `HOLD#` y `WP#`. La falla es del chip: la FM25V02 se dañó por descarga electrostática. Por esa razón se volvió a la PSRAM.

## 5. Archivos de esta carpeta

| Archivo | Qué es |
|---|---|
| `MappedSPIRAM_mariapaula_original.v` | controlador de María Paula, sin cambios |
| `MappedSPIRAM_mariapaula_wren.v` | el mismo, con `WREN` antes de cada escritura |
| `MappedSPIRAM_mariapaula_wren_prueba_rdid_9F.v` | variante de diagnóstico: lee con `9F` |
| `fpga_top_hold_wp_en_alto.v` | top con `HOLD#` y `WP#` en 1 |
| `fpga_femto_hold_wp_pulldown_miso.peri.xml` | pines, con pull-down en MISO |
| `capturas/*.sr` | 6 capturas del analizador lógico |

## 6. Créditos

- María Paula: controlador `MappedSPIRAM` para la F-RAM.
- Hoja de datos de la FM25V02 (Infineon/Cypress), consultada para los comandos y el identificador; no se incluye en el repositorio.
