# 01. Multiplicador serie mult_ASM: FSM en dos procesos y simulación post-síntesis

Objetivo: reescribir la unidad de control del multiplicador serie `mult_ASM` como una máquina de estados (FSM) de dos procesos y dejar funcionando la simulación post-síntesis desde el Makefile.
Resultado: las 20 pruebas del testbench pasan en RTL, en la netlist ECP5 y en la netlist sky130. La síntesis sky130 no infiere latches y da 449 celdas y 3997.58 um2.

## 1. Contexto

Esta fue la tarea del 16 de septiembre de 2026 del curso "Temas Avanzados en Técnicas Digitales" (UNAL, prof. Carlos Camargo).
El punto de partida es el core `femtoRV/cores/mult_ASM` del repositorio del profesor: https://github.com/cicamargoba/VLSI

El core es un multiplicador de 16 x 16 bits con resultado de 32 bits.
Funciona por corrimiento y suma (shift-add): en cada ciclo mira el bit menos significativo de B, suma A al producto parcial si ese bit vale 1, y después corre A a la izquierda y B a la derecha.
El datapath tiene cuatro bloques: `lsr` (corre A), `rsr` (corre B), `acc` (acumula el producto `pp`) y `comp` (indica si B ya es 0 y cuál es su bit 0).
La unidad de control `control_mult` decide en qué ciclo se carga, se suma o se corre.

![Diagrama de bloques](img/diagrama_bloques.png)
*Figura 1. Unidad de control y datapath del multiplicador (tomada de Informe_mult_ASM_FSM.pdf).*

Según el informe (página 2), la versión original tenía tres problemas:

- La FSM estaba en un solo bloque `always @(posedge clk)` con asignaciones bloqueantes y salidas registradas.
- El datapath usaba el flanco de bajada del reloj para compensar el retardo de esas salidas.
- El Makefile dependía de rutas absolutas del computador del profesor (`/home/carlos/.volare`, `/openlane/...`, `/Work/...`), por eso la simulación post-síntesis no corría en otra máquina.

Como referencia, este es el esquemático de la versión original generado por el profesor con netlistsvg (`mult_32.svg`, commit `7eb0cfd`, anterior a esta tarea):

![Esquemático original](img/mult_32_original.png)
*Figura 2. Esquemático de la versión original (archivo del profesor Carlos Camargo, convertido a PNG con inkscape). En esa versión la entrada `lsb_B` de la unidad de control está fija en 0.*

## 2. Qué se hizo

**Paso 1. FSM en dos procesos.**
Una FSM de dos procesos separa la memoria de la lógica.
El primer proceso es solo el registro de estado y cambia en el flanco de subida.
El segundo proceso es combinacional (`always @(*)`) y calcula el estado siguiente y las salidas.
Al inicio de ese segundo bloque todas las salidas y `next_state` reciben un valor por defecto.
Por esa razón ninguna salida queda sin asignar en algún estado, y el sintetizador no infiere latches (sección 1.4 del libro del curso, citada en el informe).

control_mult.v:

```verilog
    // ---- 1) registro de estado ----
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S_IDLE;
        else
            state <= next_state;
    end

    // ---- 2) logica de estado siguiente y de salidas (Mealy) ----
    always @(*) begin
        // valores por defecto: evitan latches
        sh         = 1'b0;
        reset      = 1'b0;
        add        = 1'b0;
        done       = 1'b0;
        next_state = state;

        case (state)
            S_IDLE: begin
                if (init) begin
                    reset      = 1'b1;      // PP=0, A=MD, B=MR
                    next_state = S_OP;
                end
            end

            S_OP: begin
                if (z) begin
                    next_state = S_DONE;    // B == 0 : fin
                end else begin
                    add        = lsb_B;     // LSB(B)=1 -> PP = PP + A
                    next_state = S_SHIFT;
                end
            end

            S_SHIFT: begin
                sh         = 1'b1;          // A<<1 , B>>1
                next_state = S_OP;
            end

            S_DONE: begin
                done = 1'b1;                // PP valido hasta un nuevo init
                if (init) begin
                    reset      = 1'b1;      // nueva multiplicacion
                    next_state = S_OP;
                end
            end

            default: next_state = S_IDLE;
        endcase
    end
```

La FSM tiene 4 estados codificados en 2 bits: `S_IDLE` = 00, `S_OP` = 01, `S_SHIFT` = 10 y `S_DONE` = 11.
El reset `rst` es asíncrono y lleva la FSM a `S_IDLE`.
Desde `S_DONE` se puede arrancar otra multiplicación con `init` sin pasar por `S_IDLE`.

![Diagrama de estados](img/diagrama_estados.png)
*Figura 3. Diagrama de estados de `control_mult` (tomado de Informe_mult_ASM_FSM.pdf).*

**Paso 2. Datapath y puertos.**
Todos los registros del datapath pasaron al flanco de subida con asignaciones no bloqueantes.
Los módulos usan puertos estilo ANSI y el ancho quedó parametrizado con `N = 16`.

**Paso 3. Testbench autocomprobable.**
`mult_32_TB.v` aplica 20 multiplicaciones: el vector original del profesor (0x00F7 x 0x007F), casos límite, 8 vectores aleatorios y un arranque directo desde `S_DONE`.
Para cada vector compara `pp` con `A*B` calculado por el simulador e imprime PASS o FAIL.
El mismo testbench sirve para RTL y para las netlists, porque solo usa los puertos de `mult_32`.

**Paso 4. Makefile y script de síntesis sky130.**
El Makefile nuevo no usa rutas absolutas.
La liberty sky130 se busca en `~/.volare`, `~/.ciel`, `$PDK_ROOT` o `../../lib`, y se puede forzar con `SKY_LIB=`.
La síntesis sky130 la hace `synth_sky.tcl`, que no depende del `config.tcl` de OpenLane.

Targets del Makefile:

| Target | Qué hace |
|---|---|
| `sim` / `sim_run` | Simulación RTL (con GTKWave / sin GTKWave) |
| `sim_post_syn` / `sim_post_syn_run` | Síntesis `synth_ecp5` y simulación con celdas ECP5 de Yosys |
| `sim_post_syn_sky` / `sim_post_syn_sky_run` | Síntesis con `synth_sky.tcl` y simulación con celdas `sky130_fd_sc_hd` |
| `get_lib` | Descarga la liberty sky130 si no está instalada |
| `svg` | Esquemáticos con netlistsvg (opcional) |
| `clean` | Borra simulaciones, netlists y logs |

Makefile (síntesis y simulación sky130):

```make
$(TOP)_synth_sky.v: $(OBJS) synth_sky.tcl
	@test -n "$(SKY_LIB)" || { echo "ERROR: no se encontro $(SKY_LIB_NAME). Ejecute 'make get_lib' o indique SKY_LIB=/ruta.lib"; exit 1; }
	mkdir -p synthesis
	SKY_LIB="$(SKY_LIB)" DESIGN_NAME=$(TOP) VERILOG_FILES="$(OBJS)" yosys -l synth_sky.log -c synth_sky.tcl

sim_post_syn_sky_run: $(TOP)_synth_sky.v $(TB)
	rm -f $(TARGET)_TB.vcd
	iverilog -DFUNCTIONAL -DUNIT_DELAY=#1 -o sim_post_syn_sky_PS.vpp -s $(TOP)_TB $(TB) $(TOP)_synth_sky.v $(SKY_MODELS)
	vvp sim_post_syn_sky_PS.vpp
```

## 3. Resultados

### 3.1 Simulación RTL y post-síntesis

Las 20 pruebas pasan.
La salida siguiente se obtuvo al volver a correr `make sim_post_syn_sky_run` el 2026-12-09 sobre los archivos del commit `3857800` (Yosys 0.52, Icarus Verilog).
La simulación RTL (`make sim_run`) imprime exactamente las mismas 20 líneas PASS con los mismos ciclos.

```
PASS  A=0x00f7  B=0x007f  pp=0x00007a89  (16 ciclos)
PASS  A=0x0000  B=0x0000  pp=0x00000000  (2 ciclos)
PASS  A=0x1234  B=0x0000  pp=0x00000000  (2 ciclos)
PASS  A=0x0000  B=0x5678  pp=0x00000000  (32 ciclos)
PASS  A=0x0001  B=0x0001  pp=0x00000001  (4 ciclos)
PASS  A=0xffff  B=0x0001  pp=0x0000ffff  (4 ciclos)
PASS  A=0x0001  B=0xffff  pp=0x0000ffff  (34 ciclos)
PASS  A=0xffff  B=0xffff  pp=0xfffe0001  (34 ciclos)
PASS  A=0x8000  B=0x8000  pp=0x40000000  (34 ciclos)
PASS  A=0x1234  B=0x5678  pp=0x06260060  (32 ciclos)
PASS  A=0xabcd  B=0x00ff  pp=0x00ab2133  (18 ciclos)
...
PASS  A=0x0003  B=0x0005  pp=0x0000000f  (8 ciclos)
------------------------------------------------
RESULTADO: 20 pruebas, todas PASS
------------------------------------------------
```

El número de ciclos depende de la posición del bit más alto de B, porque la FSM termina apenas B vale 0.
Por ejemplo, 0x00F7 x 0x007F tarda 16 ciclos; según el informe, la versión original tardaba 25.

![Simulación RTL](img/sim_rtl_20_vectores.png)
*Figura 4. Simulación RTL de las 20 multiplicaciones del testbench (tomada de Informe_mult_ASM_FSM.pdf, Figura 5).*

![Simulación post-síntesis sky130](img/sim_post_sintesis_sky130.png)
*Figura 5. Simulación post-síntesis con la netlist sky130_fd_sc_hd (modelos FUNCTIONAL, UNIT_DELAY=#1), primer vector: `pp` llega a 0x00007A89 (tomada de Informe_mult_ASM_FSM.pdf). Los pulsos cortos en `done` son glitches de 1 ns de la lógica combinacional de la netlist.*

### 3.2 Síntesis sky130

El registro `synthesis/mult_32_sky.stat` del commit `3857800` se generó con Yosys 0.69+post y la liberty `sky130_fd_sc_hd__tt_025C_1v80`.

synthesis/mult_32_sky.stat:

```
      449    4E+03 cells
        3   75.072   sky130_fd_sc_hd__dfrtp_1
        1   26.275   sky130_fd_sc_hd__dfstp_1
       48  960.922   sky130_fd_sc_hd__dfxtp_1
       32  960.922   sky130_fd_sc_hd__edfxtp_1
...
   Chip area for module '\mult_32': 3997.584000
     of which used for sequential elements: 2023.190400 (50.61%)
```

El chequeo previo a la síntesis no encontró problemas (`synthesis/report_pre_synth.sky`: "Found and reported 0 problems.").
La FSM queda con 4 flip-flops (3 `dfrtp` y 1 `dfstp`) y no con 2.
La razón está en `synthesis/synth_sky.log`: el pase `fsm` de Yosys la recodificó a one-hot.

synthesis/synth_sky.log:

```
Found FSM state register mult_32.control0.state.
...
Recoding FSM `$fsm$\control0.state$120' from module `\mult_32' using `auto' encoding:
  mapping auto encoding to `one-hot` for this FSM.
```

El informe (Tabla 1 y sección 6.3) compara las dos versiones sintetizadas con el mismo flujo (Yosys 0.69, sky130):

| Métrica | Original | Nuevo |
|---|---|---|
| Celdas totales | 505 | 449 |
| Área de celdas (um2) | 4644.45 | 3997.58 |
| Flip-flops | 91 | 84 |
| Latches | 0 | 0 |
| Ciclos para 0x00F7 x 0x007F | 25 | 16 |

Los archivos `1-synthesis*.stat*` de la carpeta `synthesis/` son del flujo OpenLane original del profesor (618 celdas, 4660.72 um2 en `1-synthesis.AREA_0.stat.rpt`).
No se deben comparar directamente con 3997.58 um2, porque usan otros scripts de ABC.

## 4. Cómo reproducirlo

Requisitos: `iverilog`, `yosys`, `gtkwave` (opcional), la liberty `sky130_fd_sc_hd__tt_025C_1v80.lib` y los modelos Verilog de sky130 (`sky130_fd_sc_hd.v` y `primitives.v`).
Todos los comandos se corren dentro de `src/`.

Simulación RTL:

```sh
cd src
make sim_run        # o "make sim" para abrir GTKWave con sim_mult.gtkw
```

Simulación post-síntesis sky130.
El Makefile busca los modelos en `../../verilog_model/`, que existe en el repositorio VLSI del profesor pero no en este.
Por eso se indican las rutas en la línea de comandos:

```sh
cd src
make sim_post_syn_sky_run \
  SKY_LIB=/ruta/a/sky130_fd_sc_hd__tt_025C_1v80.lib \
  SKY_MODELS="/ruta/a/verilog_model/sky130_fd_sc_hd.v /ruta/a/verilog_model/primitives.v"
```

Simulación post-síntesis ECP5.
El Makefile pide la carpeta de datos de Yosys a `yosys-config`; si ese comando no existe (el paquete `yosys` de Debian no lo trae), se indica a mano:

```sh
cd src
make sim_post_syn_run YOSYS_DATDIR=/usr/share/yosys
```

Las tres variantes se volvieron a correr el 2026-12-09 en Debian 13 con estas sustituciones y las tres dieron "RESULTADO: 20 pruebas, todas PASS".

## 5. Archivos de esta carpeta

| Archivo | Contenido |
|---|---|
| `src/control_mult.v` | Unidad de control: FSM de dos procesos |
| `src/mult_32.v` | Módulo superior: instancia control y datapath |
| `src/lsr.v`, `src/rsr.v`, `src/acc.v`, `src/comp.v` | Datapath: corrimientos, acumulador y comparador |
| `src/mult_32_TB.v` | Testbench autocomprobable de 20 vectores |
| `src/Makefile` | Targets de simulación RTL, post-síntesis ECP5 y sky130 |
| `src/synth_sky.tcl` | Script de síntesis Yosys sobre `sky130_fd_sc_hd` |
| `src/sim_mult.gtkw`, `src/sim_mult_post_synt.gtkw` | Configuraciones de GTKWave |
| `synthesis/mult_32_sky.stat` | Estadísticas de celdas y área (Yosys 0.69+post) |
| `synthesis/synth_sky.log` | Log completo de la síntesis sky130 |
| `synthesis/report_pre_synth.sky` | Chequeo previo a la síntesis (0 problemas) |
| `synthesis/1-synthesis*.stat*`, `synthesis/synthesis.sdc` | Resultados del flujo OpenLane original del profesor |
| `Informe_mult_ASM_FSM.pdf` | Informe de la tarea (17 páginas) |
| `img/` | Figuras de este README; `mult_32_original.svg` es el esquemático original del profesor |

## 6. Créditos y referencias

- Core `mult_ASM`, esquemático original y flujo OpenLane: prof. Carlos Iván Camargo Bareño, https://github.com/cicamargoba/VLSI
- Ejemplo de FSM de dos procesos: clase del 9 de septiembre de 2026 del mismo curso.
- Trabajo original de esta tarea: commit `3857800` (rama `tarea-mult-asm`) del repositorio VLSI local, 2026-09-16.
- Figuras 1, 3, 4 y 5: extraídas de `Informe_mult_ASM_FSM.pdf`.
