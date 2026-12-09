# 10. ¿Cabe el SoC con OpenRAM en un tile 4x2 de Tiny Tapeout?

**Objetivo.** Pasar por el flujo físico de Tiny Tapeout (LibreLane 2.4.2) el SoC con el banco de registros en OpenRAM (sección 09) y ver si cabe en un tile 4x2, que es el máximo permitido.

**Resultado (2026-12-02).** Con la memoria de 2 puertos **no cabe**: el ruteo se desborda. Con la de 1 puerto queda cerca: el desborde baja de 1 222 a 176 y los errores de ruteo de 1 083 a 84. Pero la alimentación de la memoria todavía no queda conectada.

## 1. Contexto

### 1.1 El espacio disponible

Un tile 4x2 mide 682,64 × 225,76 µm (`DIE_AREA` del flujo). El SoC fabricado, con el banco en flip-flops, ya iba en un 4x2.

### 1.2 Estimación de área con Yosys

Antes del flujo completo se sintetizó cada versión con las celdas de sky130:

| Versión | Lógica | Memoria | Total | Ocupación del tile |
|---|---|---|---|---|
| Fabricado (banco en flip-flops) | 76 870 µm² | — | 76 870 µm² | 50 % |
| Con OpenRAM de 2 puertos | 26 484 µm² | 74 235 µm² | 100 719 µm² | 65 % |

El banco en flip-flops ocupaba unos 50 400 µm². La memoria de 2 puertos ocupa 74 235 µm², es decir, un 47 % más. Para solo 1 024 bits pesa más la circuitería de alrededor (decodificadores, amplificadores y anillo) que las celdas de bit.

## 2. Cómo se declara la memoria en LibreLane

La memoria no se sintetiza: OpenRAM ya la dibujó. Se declara como macro en `src/config.json`, con su posición y la conexión de alimentación:

un_puerto/src/config.json:
```json
"MACROS": {
  "sky130_sram_32x32": {
    "instances": {
      "femto0.CPU.registerFile": { "location": [382.72, 62.56], "orientation": "N" }
    },
    "gds": ["dir::macros/sky130_sram_32x32.gds"],
    "lef": ["dir::macros/sky130_sram_32x32.lef"],
    "nl": ["dir::macros/sky130_sram_32x32.v"],
    "lib": { "*": ["dir::macros/sky130_sram_32x32_TT_1p8V_25C.lib"] }
  }
},
"PDN_MACRO_CONNECTIONS": ["femto0.CPU.registerFile VPWR VGND vccd1 vssd1"]
```

El formato se tomó del proyecto `DataCache` de la DTU ([os-chip-design/dtu-soc-2026](https://github.com/os-chip-design/dtu-soc-2026/blob/main/openlane/DataCache/config.json)), que también usa una memoria OpenRAM de sky130.

## 3. Errores y cómo se resolvieron

| # | Error | Causa | Arreglo |
|---|---|---|---|
| 1 | `%Error-PINNOTFOUND: ... Parameter not found: 'VERBOSE'` | `VERBOSE` solo existe en el modelo de simulación; para LibreLane la memoria es una caja negra | quitar `#(.VERBOSE(0))` de la instancia |
| 2 | `[ERROR PDN-0233] Failed to generate full power grid.` | LibreLane conecta la memoria en met4–met5, y Tiny Tapeout no tiene met5 | `src/pdn_config.tcl` con la conexión en met3–met4, como en [`tt_um_openram_top`](https://github.com/TinyTapeout/tinytapeout-sky-25a-sources/blob/main/tt_um_openram_top/src/pdn_config.tcl) de los autores de OpenRAM, y halos en 0 |
| 3 | `[ERROR GPL-0120] instance femto0.CPU.registerFile width is larger than core.` | con la memoria pegada al borde, el colocador solo veía filas de un lado (`CoreBBox` hasta 289,8 µm), más angostas que la memoria | dejar filas a los dos lados de la memoria |

pdn_config.tcl (única línea distinta del script por defecto de LibreLane):
```
-    -layers "$::env(FP_PDN_VERTICAL_LAYER) $::env(FP_PDN_HORIZONTAL_LAYER)"
+    -layers "met3 met4"
```

## 4. Dónde se ve si cabe

El ruteo global (paso 38, `openroad-globalrouting.log`) compara las pistas de cable que hay en cada capa contra las que se necesitan. Si el `Total Overflow` no es 0, el ruteo detallado no va a cerrar limpio.

Memoria de 2 puertos, centrada:
```
[WARNING GRT-0115] Global routing finished with overflow.
Layer         Resource        Demand        Usage (%)    Max H / Max V / Total Overflow
met1             16495         17479          105.97%             6 /  2 / 6117
met2             14942          8925           59.73%             1 /  3 / 88
met3             10871          4062           37.37%             5 /  0 / 814
met4              5580           911           16.33%             0 /  1 /  6
Total            47888         31802           66.41%            14 / 10 / 7450
```

Memoria de 1 puerto, arriba a la derecha:
```
met1             22520         10119           44.93%             4 /  1 / 80
met2             21308          7612           35.72%             1 /  2 / 29
met3             15403          4074           26.45%             3 /  1 / 56
met4              7793           525            6.74%             1 /  1 /  2
Total            67024         22339           33.33%            10 /  6 / 176
```

## 5. Resultados de las corridas

| Corrida | Posición | Densidad | Overflow global | Errores tras el ruteo detallado | Alimentación |
|---|---|---|---|---|---|
| 2 puertos | centrada `[157.32, 10.88]` | 70 % | 7 450 | 5 836 tras 61 rondas (4 h, sin bajar) | memoria sin conectar |
| 2 puertos | derecha `[293.94, 10.88]` | 55 % | 1 222 | 1 083 en 10 rondas | 73 706 violaciones |
| 1 puerto | arriba a la derecha `[382.72, 62.56]` | 55 % | 176 | 84 en 10 rondas (95 → 84, bajando) | 5 908 violaciones |

![Colocación con la memoria de 2 puertos centrada](img/area_4x2_openram.png)

*Corrida con la memoria de 2 puertos centrada. Cada punto es una celda de lógica; la memoria parte el tile en dos franjas de unos 155 µm y los cables quedan atrapados en las rendijas de arriba y de abajo.*

![Colocación con la memoria de 1 puerto](img/area_4x2_openram_1rw.png)

*Corrida con la memoria de 1 puerto arriba a la derecha. La lógica queda en un solo bloque, debajo de los pines de Tiny Tapeout, y en una franja de unos 60 µm bajo la memoria.*

### 5.1 Por qué la memoria de 1 puerto va arriba a la derecha

- Los 43 pines de Tiny Tapeout están en el borde de arriba, entre x = 30,8 y 146,7 µm. Si la memoria va a la izquierda, queda debajo de ellos.
- 68 de los pines de señal de la memoria están en su borde de abajo. Por eso se deja espacio debajo de ella.

### 5.2 Lo que falta: la alimentación de la memoria

Las 5 908 violaciones de la red de alimentación son todas del anillo de la memoria. Un ejemplo:
```
[WARNING PSM-0038] Unconnected node on net VPWR at location (383.590um, 63.430um), layer: met3.
```
Las tiras de met4 del chip terminan en y = 62,58 µm. La memoria empieza en 62,56 µm, así que la tocan apenas 0,02 µm y no pasan sobre su anillo de met3. Para conectarla hay que hacer que algunas tiras crucen la memoria por zonas sin pines en met4. Medidas en el `.lef`, en coordenadas de la memoria, son de x = 1,74 a 31,1 µm y de x = 270,3 a 285,6 µm.

## 6. Conclusión

Con la memoria de 2 puertos, el SoC no cabe en un 4x2: la memoria ocupa más de la mitad del ancho del tile y no deja espacio para cablear. Con la de 1 puerto, el ruteo casi cierra. Falta conectar la alimentación de la memoria y correr más rondas de ruteo para confirmarlo.

## 7. Cómo reproducirlo

1. Copiar el proyecto de Tiny Tapeout del femto (sección 02) y reemplazar `info.yaml` y `src/` por los de `dos_puertos/` o `un_puerto/`.
2. Crear `src/macros/` con los archivos de la memoria de la sección 09 (`generacion/`).
3. Correr:
   ```
   source <venv>/bin/activate
   export PDK_ROOT=<ruta al pdk> PDK=sky130A
   ./tt/tt_tool.py --create-user-config
   ./tt/tt_tool.py --harden
   ```
4. Revisar la tabla del ruteo global:
   ```
   rg -A10 'GRT-0115|Final congestion' runs/wokwi/38-openroad-globalrouting/openroad-globalrouting.log
   ```

`"DRT_OPT_ITERS": 10` en `config.json` limita el ruteo detallado a 10 rondas. Así una corrida que no cierra falla en minutos y no en horas.

## 8. Créditos

- [TinyTapeout/tinytapeout-sky-25a-sources, `tt_um_openram_top`](https://github.com/TinyTapeout/tinytapeout-sky-25a-sources/tree/main/tt_um_openram_top) (VLSIDA): conexión de alimentación met3–met4 para memorias de OpenRAM.
- [os-chip-design/dtu-soc-2026](https://github.com/os-chip-design/dtu-soc-2026): formato del bloque `MACROS`.
