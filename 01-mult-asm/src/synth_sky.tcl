# ============================================================
# synth_sky.tcl  -  sintesis de mult_32 sobre celdas sky130_fd_sc_hd
# Uso (desde el Makefile):
#   SKY_LIB=<ruta .lib> DESIGN_NAME=mult_32 VERILOG_FILES="a.v b.v" yosys -c synth_sky.tcl
# Es autocontenido: NO depende de config.tcl de OpenLane ni de rutas
# absolutas de otra maquina.
# ============================================================
yosys -import

set lib   $::env(SKY_LIB)
set top   $::env(DESIGN_NAME)
set files $::env(VERILOG_FILES)

if { ![file exists $lib] } {
    log -stderr "\[ERROR] No se encuentra la liberty sky130: $lib"
    exit 1
}

read_liberty -lib -ignore_miss_dir -setattr blackbox $lib
foreach f $files { read_verilog -sv $f }

hierarchy -check -top $top
tee -o synthesis/report_pre_synth.sky check
synth -top $top -flatten
opt -purge
dfflibmap -liberty $lib
abc -liberty $lib
opt_clean -purge
setundef -zero
hilomap -singleton -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO
tee -o synthesis/${top}_sky.stat stat -liberty $lib
check -assert
write_verilog -noattr -noexpr -nohex -nodec ${top}_synth_sky.v
