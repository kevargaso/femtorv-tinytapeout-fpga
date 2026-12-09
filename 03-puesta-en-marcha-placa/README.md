# 03. Puesta en marcha de la placa ECB_T8_T113 V0.2

**Objetivo.** Comprobar que la placa ECB_T8_T113 V0.2, diseñada por el profesor Carlos Camargo, funciona, antes de usarla para correr el SoC FemtoRV en su FPGA (Efinix Trion T20).

**Resultado (2026-10-07).** Las fuentes de alimentación dieron valores correctos. El oscilador de 33,333 MHz (X2) estaba dañado y se reemplazó. Después de eso, un primer diseño (blinky) quedó funcionando en la FPGA.

![Render de la placa](img/placa_render.png)

*Render 3D de la ECB_T8_T113 (KiCad).*

## 1. Qué se hizo

1. Primero se midieron las fuentes de alimentación de la FPGA. Todas estuvieron dentro de tolerancia; por ejemplo, `VCC-3V3_EXT` marcó 3,41 V.
2. Luego se hizo un blinky: un contador que hace cambiar una salida (pin 115, J11 pin 4) cada 2 s, con el reloj de 33,333 MHz pasando por el PLL.
3. El diseño configuró la FPGA, pero la salida se quedó fija en 0. Al medir el pin 75, la entrada del reloj, el multímetro marcó **3,11 V en DC**.
4. Se reemplazó el oscilador X2 y el blinky funcionó.

## 2. La lección: cómo saber si un reloj oscila con un multímetro

Un multímetro en DC no sigue una señal de 33 MHz: muestra su promedio. Un reloj cuadrado entre 0 y 3,3 V, con ciclo útil del 50 %, promedia cerca de 1,6 V.

| Lectura en DC del pin del reloj | Qué significa |
|---|---|
| cerca de VCC/2 (unos 1,6 V) | el oscilador está oscilando |
| cerca de VCC (3,11 V en este caso) | la salida está pegada en alto: no oscila |

Por esa razón, cuando un diseño "no hace nada", lo primero es medir el reloj así.

## 3. Resultados del blinky

Simulación (`sim/blinky_tb.log`):
```
PASS
blinky_tb.v:45: $finish called at 676000 (1ps)
```

Recursos en la T20 (`reportes/blinky.res.csv`): 27 flip-flops, 25 sumadores y 23 LUT.

Frecuencia máxima (`reportes/blinky.timing_resumen.rpt`):
```
    clk         6.041        165.536         (R-R)
```
Son 165,5 MHz, muy por encima de los 33,333 MHz del reloj real.

## 4. Archivos de esta carpeta

| Archivo | Qué es |
|---|---|
| `rtl/blinky.v`, `rtl/blinky_tb.v` | diseño y banco de prueba |
| `efinity/` | proyecto de Efinity 2024.2 (pines y PLL) |
| `reportes/` | recursos, tiempos y resultado de la grabación |
| `sim/blinky_tb.log` | salida de la simulación |

## 5. Créditos

- Prof. Carlos Camargo: diseño de la placa ECB_T8_T113.
