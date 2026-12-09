# Simulación post-layout de tt_um_femto con el MappedSPIFlash corregido

Todo en WSL (Debian 13). Carpeta de trabajo: `<ruta>/ttsky25b-work`. Versiones fijadas igual que el tapeout
(ver `VLSI/Docs/create_SDK_TinyTapeOut.sh`).

## 1. Proyecto del tapeout y copia con la corrección

```bash
mkdir -p <ruta>/ttsky25b-work && cd <ruta>/ttsky25b-work
git clone https://github.com/cicamargoba/femto_UN.git femto_UN
git -C femto_UN checkout --detach baab83f5b7fe16083744b88fc54fe699873517e1   # commit fabricado
cp -a femto_UN femto_UN_fix
patch femto_UN_fix/src/MappedSPIFlash.v < para_profe/MappedSPIFlash.patch   # los 6 cambios
```

## 2. Dependencias del host (una sola vez)

```bash
sudo apt-get install -y docker.io git jq make python3-venv python3-pip python3-tk \
     build-essential libffi-dev libssl-dev librsvg2-bin pngquant xz-utils curl
sudo usermod -aG docker $USER          # luego abrir sesion nueva (o usar: sg docker -c "...")
sudo systemctl enable --now docker
```

## 3. tt-support-tools y LibreLane 2.4.2

```bash
cd <ruta>/ttsky25b-work
git clone https://github.com/TinyTapeout/tt-support-tools.git tt-support-tools
git -C tt-support-tools checkout --detach 690a4c847059646d8c2a5c1da263dfd7175568e3
cp -a tt-support-tools femto_UN/tt
cp -a tt-support-tools femto_UN_fix/tt

/usr/bin/python3 -m venv venv
venv/bin/pip install --upgrade pip wheel
venv/bin/pip install -r femto_UN_fix/tt/requirements.txt
venv/bin/pip install "librelane==2.4.2"
```

## 4. Hardening (flujo físico: síntesis, place & route, CTS, DRC, LVS)

Descarga sola la imagen Docker de LibreLane y el PDK sky130A rev `0fe599b` (la del tapeout).

```bash
cd <ruta>/ttsky25b-work/femto_UN_fix
mkdir -p <ruta>/ttsky25b-work/pdk
sg docker -c 'source <ruta>/ttsky25b-work/venv/bin/activate && \
  export PDK_ROOT=<ruta>/ttsky25b-work/pdk PDK=sky130A && \
  ./tt/tt_tool.py --create-user-config && ./tt/tt_tool.py --harden'
```

Salidas en `femto_UN_fix/runs/wokwi/final/`: `pnl/tt_um_femto.pnl.v` (netlist post-layout con pines de
alimentación), `sdf/`, `gds/`, `metrics.json`.
Resultado: DRC 0, LVS 0; esquina típica setup +4.37 ns, hold +0.30 ns (a 40 MHz).

## 5. Testbench para simulación de compuertas

Copia de `VLSI/tinytapeout/tt_um_femto_TB.v` volcando solo las señales del testbench (el volcado completo de
la netlist pesa varios GB):

```bash
mkdir -p <ruta>/ttsky25b-work/sim && cd <ruta>/ttsky25b-work/sim
python3 - <<'PY'
import re, os
s = open(os.path.expanduser('<ruta>/VLSI/tinytapeout/tt_um_femto_TB.v')).read()
s = s.replace('$dumpvars(-1,uut);', '$dumpvars(1, tt_um_femto_TB);')
s = re.sub(r'`ifdef SIM.*?`endif', '', s, flags=re.S)
open('tb_gl.v', 'w').write(s)
PY
```

## 6. Simulación post-layout

Modelo de flash: `VLSI/femtoRV/cores/sim_spi_flash/spiflash.v` (original de PicoSoC, flanco de SUBIDA).
Firmware: `VLSI/femtoRV/firmware_flash.hex` (Hello World, SIN fix_shift).

```bash
V=<ruta>/VLSI; W=<ruta>/ttsky25b-work
# corregida
mkdir -p $W/sim/gl_fix && cd $W/sim/gl_fix
cp $V/femtoRV/firmware_flash.hex .
cp $W/femto_UN_fix/runs/wokwi/final/pnl/tt_um_femto.pnl.v .
iverilog -DUSE_POWER_PINS -DFUNCTIONAL -DUNIT_DELAY=#1 -I $V/tinytapeout -o sim.vpp -s tt_um_femto_TB \
  $W/sim/tb_gl.v tt_um_femto.pnl.v $V/femtoRV/cores/sim_spi_flash/spiflash.v \
  $V/tinytapeout/verilog_model/sky130_fd_sc_hd.v $V/tinytapeout/cores/sim_spi_ram/spiram.v \
  $V/tinytapeout/verilog_model/primitives.v
vvp sim.vpp                       # ~5 min, genera tt_um_femto_TB.vcd

# fabricada (misma prueba, netlist del tapeout)
mkdir -p $W/sim/gl_fabricado && cd $W/sim/gl_fabricado
cp $V/femtoRV/firmware_flash.hex .
iverilog -DUSE_POWER_PINS -DFUNCTIONAL -DUNIT_DELAY=#1 -I $V/tinytapeout -o sim.vpp -s tt_um_femto_TB \
  $W/sim/tb_gl.v $V/tinytapeout/tt_um_femto.v $V/femtoRV/cores/sim_spi_flash/spiflash.v \
  $V/tinytapeout/verilog_model/sky130_fd_sc_hd.v $V/tinytapeout/cores/sim_spi_ram/spiram.v \
  $V/tinytapeout/verilog_model/primitives.v
vvp sim.vpp
```

## 7. Análisis de resultados

```bash
H=<ruta>/VLSI/CLASES-UNAL/herramientas
for d in gl_fix gl_fabricado; do
  cd <ruta>/ttsky25b-work/sim/$d
  python3 $H/spi_decode.py tt_um_femto_TB.vcd --cs tt_um_femto_TB.spi_cs --sck tt_um_femto_TB.spi_clk \
      --mosi tt_um_femto_TB.spi_mosi --miso tt_um_femto_TB.spi_miso --max 6       # tabla SPI
  python3 $H/uart_txd.py tt_um_femto_TB.vcd tt_um_femto_TB.TXD 8320               # texto del UART
  python3 $H/spi_vcd_annotate.py tt_um_femto_TB.vcd postlayout_spi.vcd --cs tt_um_femto_TB.spi_cs \
      --sck tt_um_femto_TB.spi_clk --mosi tt_um_femto_TB.spi_mosi --miso tt_um_femto_TB.spi_miso
  gtkwave postlayout_spi.vcd ../postlayout_spi.gtkw &
done
```

| | Fabricada | Corregida |
|---|---|---|
| Primeras transacciones | `06`, `06` | `03` |
| Pulsos por lectura | 64 / 65 | 64 (2438 de 2438) |
| SCK al bajar CS_N | 1 en las dos primeras | 0 en todas |
| UART | vacío | `Hello World from femto UN` |

Nota: la simulación con SDF (retardos reales) no se pudo hacer con Icarus Verilog: los modelos sky130 con
timing usan las señales `*_delayed` de `$setuphold`, que Icarus no implementa (todo queda en X aun sin SDF).
El timing lo cubre el STA del flujo (paso 4).
