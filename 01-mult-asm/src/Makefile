# ============================================================
# Makefile - multiplicador serie mult_32 (mult_ASM)
#
#   make sim               simulacion RTL            + GTKWave
#   make sim_post_syn      simulacion post-sintesis (celdas ECP5)   + GTKWave
#   make sim_post_syn_sky  simulacion post-sintesis (celdas sky130) + GTKWave
#   make *_run             igual que arriba pero sin abrir GTKWave
#   make get_lib           descarga la liberty sky130 si no esta instalada
#   make svg               esquematico con netlistsvg (opcional)
#   make clean
#
# Herramientas: iverilog/vvp, yosys (>=0.9), gtkwave; opcional: netlistsvg
# ============================================================
TARGET = mult_32
TOP    = mult_32

# ---- fuentes RTL ----
OBJS = mult_32.v acc.v comp.v control_mult.v lsr.v rsr.v
TB   = $(TARGET)_TB.v

# ---- modelos de simulacion ----
# yosys-config --datdir entrega la carpeta 'share' de yosys, sin importar
# donde este instalado (apt, brew, conda, /usr/local, ...)
YOSYS_DATDIR   := $(shell yosys-config --datdir)
# cells_sim.v incluye dos veces cells_ff.vh/cells_io.vh -> se usa -DNO_INCLUDES + -I
ECP5_SIM_CELLS  = $(YOSYS_DATDIR)/ecp5/cells_sim.v
SKY_MODELS      = ../../verilog_model/sky130_fd_sc_hd.v ../../verilog_model/primitives.v

# ---- liberty sky130 ----
# Se busca en las ubicaciones habituales; se puede forzar con
#   make sim_post_syn_sky SKY_LIB=/ruta/a/sky130_fd_sc_hd__tt_025C_1v80.lib
SKY_LIB_NAME = sky130_fd_sc_hd__tt_025C_1v80.lib
SKY_LIB_LOCAL = ../../lib/$(SKY_LIB_NAME)
SKY_LIB_CANDIDATES = $(HOME)/.volare/sky130A/libs.ref/sky130_fd_sc_hd/lib/$(SKY_LIB_NAME) \
                     $(HOME)/.ciel/sky130A/libs.ref/sky130_fd_sc_hd/lib/$(SKY_LIB_NAME) \
                     $(PDK_ROOT)/sky130A/libs.ref/sky130_fd_sc_hd/lib/$(SKY_LIB_NAME) \
                     $(SKY_LIB_LOCAL)
SKY_LIB ?= $(firstword $(wildcard $(SKY_LIB_CANDIDATES)))
SKY_LIB_URL = https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/sky130hd/lib/$(SKY_LIB_NAME)

IVFLAGS = -DBENCH -DSIM -DPASSTHROUGH_PLL -DBOARD_FREQ=27 -DCPU_FREQ=27

.PHONY: all sim sim_run sim_post_syn sim_post_syn_run sim_post_syn_sky sim_post_syn_sky_run get_lib svg clean

all: sim

## ---------------------
## simulacion RTL
## ---------------------
sim_run: $(TB) $(OBJS)
	rm -f a.out $(TARGET)_TB.vcd
	iverilog $(IVFLAGS) -o a.out $(TB) $(OBJS)
	vvp a.out

sim: sim_run
	gtkwave $(TARGET)_TB.vcd sim_mult.gtkw &

## ---------------------
## post-synth simulation (celdas genericas ECP5 de yosys)
## ---------------------
$(TOP).json $(TOP)_synth.v: $(OBJS)
	yosys -v3 -l synth.log -p 'synth_ecp5 -top $(TOP) -json $(TOP).json; write_verilog -attr2comment $(TOP)_synth.v' $(OBJS)

sim_post_syn_run: $(TOP)_synth.v $(TB)
	rm -f $(TARGET)_TB.vcd
	iverilog -DNO_INCLUDES -I $(YOSYS_DATDIR)/ecp5 -o sim_post_syn_PS.vpp -s $(TOP)_TB $(TB) $(TOP)_synth.v $(ECP5_SIM_CELLS)
	vvp sim_post_syn_PS.vpp

sim_post_syn: sim_post_syn_run
	gtkwave $(TARGET)_TB.vcd sim_mult_post_synt.gtkw &

## ---------------------
## post-synth simulation (celdas estandar sky130_fd_sc_hd)
## ---------------------
get_lib:
	@if [ -z "$(SKY_LIB)" ]; then \
	  echo ">> Descargando $(SKY_LIB_NAME) en $(SKY_LIB_LOCAL)"; \
	  mkdir -p $(dir $(SKY_LIB_LOCAL)); \
	  curl -L -o $(SKY_LIB_LOCAL) $(SKY_LIB_URL); \
	else echo ">> Liberty sky130: $(SKY_LIB)"; fi

$(TOP)_synth_sky.v: $(OBJS) synth_sky.tcl
	@test -n "$(SKY_LIB)" || { echo "ERROR: no se encontro $(SKY_LIB_NAME). Ejecute 'make get_lib' o indique SKY_LIB=/ruta.lib"; exit 1; }
	mkdir -p synthesis
	SKY_LIB="$(SKY_LIB)" DESIGN_NAME=$(TOP) VERILOG_FILES="$(OBJS)" yosys -l synth_sky.log -c synth_sky.tcl

sim_post_syn_sky_run: $(TOP)_synth_sky.v $(TB)
	rm -f $(TARGET)_TB.vcd
	iverilog -DFUNCTIONAL -DUNIT_DELAY=#1 -o sim_post_syn_sky_PS.vpp -s $(TOP)_TB $(TB) $(TOP)_synth_sky.v $(SKY_MODELS)
	vvp sim_post_syn_sky_PS.vpp

sim_post_syn_sky: sim_post_syn_sky_run
	gtkwave $(TARGET)_TB.vcd sim_mult_post_synt.gtkw &

## ---------------------
## esquematicos (requiere netlistsvg)
## ---------------------
svg: $(OBJS)
	yosys -p "prep -top $(TARGET); write_json $(TARGET).json" $(OBJS)
	netlistsvg $(TARGET).json -o $(TARGET).svg
	yosys -p "prep -top $(TARGET) -flatten; write_json $(TARGET)_flat.json" $(OBJS)
	netlistsvg $(TARGET)_flat.json -o $(TARGET)_flat.svg

clean:
	rm -rf a.out *.vcd *.vpp $(TOP).json $(TOP)_flat.json $(TOP)_synth.v $(TOP)_synth_sky.v synth.log synth_sky.log
