# FemtoRV: del chip de Tiny Tapeout a la FPGA

Este repositorio reúne el trabajo de Kevin Vargas en el curso **Temas Avanzados en Técnicas Digitales** (Universidad Nacional de Colombia, 2026-2), dictado por el profesor Carlos Camargo.

El hilo del curso es el SoC (System on Chip) **FemtoRV**, un procesador RISC-V pequeño que el grupo fabricó en silicio con Tiny Tapeout (`tt_um_femto`). Primero se estudió su diseño y su flujo físico. Después se montó una placa con FPGA para correr el mismo circuito, reproducir los defectos del chip y corregirlos.

## Cronología

| # | Fecha | Tarea | Resultado |
|---|---|---|---|
| [01](01-mult-asm/) | 2026-09-16 | Multiplicador `mult_ASM`: FSM en dos procesos y simulación post-síntesis | 20 de 20 pruebas pasan en RTL y en las netlists ECP5 y sky130 |
| [02](02-harden-tinytapeout/) | 2026-09-23 | Flujo físico (harden) de `tt_um_femto` en Tiny Tapeout, tile 4x2 | DRC y LVS pasan; la versión corregida imprime "Hello World" en simulación post-layout |
| [03](03-puesta-en-marcha-placa/) | 2026-10-07 | Puesta en marcha de la placa ECB_T8_T113 | Fuentes correctas, oscilador X2 reemplazado, primer blinky en la FPGA |
| [04](04-gemelo-silicio/) | 2026-11-22 y 23 | Gemelo del chip en la FPGA | Reproduce los defectos DEF-F1 y DEF-F2; con `fix_shift` imprime "Hello World" a 22,5 MHz |
| [05](05-mappedspiflash-arreglado/) | 2026-11-23 | Controlador `MappedSPIFlash` arreglado | La placa corre `hello.bin` sin `fix_shift` |

Cada carpeta tiene su propio `README.md` con el contexto, los pasos, la evidencia (registros, capturas del analizador lógico, imágenes) y los comandos para reproducirlo.

## Cómo se conectan las tareas

Primero, la tarea 01 trabaja un bloque pequeño (un multiplicador) para practicar el estilo de máquina de estados y la simulación después de la síntesis. Luego, la tarea 02 lleva el SoC completo al flujo físico de Tiny Tapeout y muestra, en simulación de compuertas, que el controlador de la flash del chip fabricado no lee bien el programa.

Para estudiar ese defecto en el banco hacía falta hardware. Por esa razón, la tarea 03 pone en marcha la placa ECB_T8_T113, que tiene una FPGA Efinix Trion T20, una flash SPI y una PSRAM. Con la placa lista, la tarea 04 carga en la FPGA el mismo RTL que se fabricó, sin cambios, y reproduce los defectos del chip. Finalmente, la tarea 05 corre el controlador corregido y explica cada cambio.

## Hardware

| Elemento | Parte |
|---|---|
| Placa | ECB_T8_T113 V0.2 (revisión `2e7ea76`) |
| FPGA | Efinix Trion T20Q144C3 |
| Reloj | oscilador de 33,333 MHz; PLL a 22,5 MHz para el SoC |
| Flash de configuración y de programa | W25Q80 (1 MB): bitstream de 0x000000 a 0x0A0149, firmware desde 0x0A1000 |
| PSRAM | APS6404L en modo SPI |
| UART al PC | FT2232H canal B, 108 173 baudios a 22,5 MHz |

## Herramientas

Efinity 2024.2, Icarus Verilog, Yosys, LibreLane 2.4.2 (flujo de Tiny Tapeout), GTKWave, PulseView y sigrok-cli, y la cadena `riscv32-unknown-elf`.

## Créditos

- Prof. Carlos Camargo: diseño del curso, repositorio [cicamargoba/VLSI](https://github.com/cicamargoba/VLSI), análisis de los defectos del controlador de la flash, arreglos DEF-F1 y DEF-F2 y el script `fix_shift.py`.
- Compañeros del curso: Nicolás Hinestroza (`MappedSPIRAM.v` y el firmware de prueba de la RAM) y Villa (controlador SPI unificado), usados en tareas posteriores.
- El SoC FemtoRV parte de [learn-fpga](https://github.com/BrunoLevy/learn-fpga) de Bruno Levy.
