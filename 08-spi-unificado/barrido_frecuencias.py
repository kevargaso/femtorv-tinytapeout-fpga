"""Frequency sweep of fpga_unificado: build, program, read UART, check the two expected lines."""
import os, re, subprocess, sys, time
B = os.path.dirname(os.path.abspath(__file__)) + '/'
EFX = os.environ.get('EFINITY_HOME', '/opt/efinity/2024.2')
#        name      M   C
CFGS = [('3MHz',   23, 256), ('12MHz', 27, 75), ('18p75MHz', 27, 48), ('22p5MHz', 27, 40),
        ('24MHz',  23, 32),  ('27MHz', 17, 21), ('30MHz', 27, 30)]
EXPECT = {'Hello World From PSRAM', 'Hello World From SPIFlash'}

def sh(cmd, timeout=900):
    return subprocess.run(['bash', '-c', cmd], capture_output=True, text=True, timeout=timeout)

def setcfg(m, c):
    f = 100.0 / 3.0 * m / c
    p = open(B + 'fpga_unificado.peri.xml').read()
    p = re.sub(r'multiplier="\d+"', f'multiplier="{m}"', p); p = re.sub(r'out_divider="\d+"', f'out_divider="{c}"', p)
    open(B + 'fpga_unificado.peri.xml', 'w').write(p)
    s = open(B + 'fpga_unificado.sdc').read()
    open(B + 'fpga_unificado.sdc', 'w').write(re.sub(r'-period [\d.]+', f'-period {1000.0 / f:.3f}', s))
    return f

rows = []
for name, m, c in CFGS:
    f = setcfg(m, c); baud = round(f * 1e6 / 208)
    r = sh(f'source {EFX}/bin/setup.sh >/dev/null 2>&1; cd {B}; for s in interface map pnr pgm; do efx_run.py fpga_unificado.xml --prj --flow $s >/dev/null 2>&1 || {{ echo FAIL $s; exit 1; }}; done; echo OK')
    if 'OK' not in r.stdout:
        rows.append((name, f, baud, 'no compilo: ' + r.stdout.strip(), '', '')); continue
    rpt = open(B + 'outflow/fpga_unificado.timing.rpt').read()
    slacks = [float(x) for x in re.findall(r'clk\s+clk\s+[\d.]+\s+(-?[\d.]+)\s+\([RF]-[RF]\)', rpt)]
    slack = min(slacks) if slacks else None
    # firmware with the 1 s delay scaled to this clock
    src = open(B + 'test_psram_spiflash.S').read().replace('li    t3, 57692', f'li    t3, {max(1, round(57692 * f / 22.5))}')
    open(B + 'fw_barrido.S', 'w').write(src)
    sh(f'cd {B} && riscv64-unknown-elf-gcc -march=rv32i -mabi=ilp32 -nostdlib -Ttext=0 -o fw_barrido.elf fw_barrido.S && riscv64-unknown-elf-objcopy -O binary fw_barrido.elf fw_barrido.bin')
    bit = open(B + 'outflow/fpga_unificado.hex').read().split()
    fw = open(B + 'fw_barrido.bin', 'rb').read()
    img = B + f'outflow/unificado_test_psram_spiflash_{name}_{baud}.hex'
    open(img, 'w').write('\n'.join(bit + ['FF'] * (0xA1000 - len(bit)) + [f'{x:02X}' for x in fw]) + '\n')
    r = sh(f'source {EFX}/bin/setup.sh >/dev/null 2>&1; python3 {EFX}/pgm/bin/efx_pgm/ftdi_program.py -m active -b "Generic Board Profile Using FT2232H" -u ftdi://0x0403:0x6010/1 {img} 2>&1 | tail -2', 300)
    if 'done' not in r.stdout:
        rows.append((name, f, baud, 'no grabo', slack, '')); continue
    time.sleep(1.5)
    rd = sh(f'''{EFX}/bin/python3 -I -c "
import serial,time
s=serial.Serial('/dev/ttyUSB1',{baud},timeout=0.05); s.reset_input_buffer(); t0=time.time(); b=b''
while time.time()-t0<6.5: b+=s.read(64)
import sys; sys.stdout.buffer.write(b)"''', 60)
    text = rd.stdout
    lines = [l for l in text.replace('\r', '').split('\n')][1:-1]     # drop partial first/last
    ok = bool(lines) and set(lines) == EXPECT
    rows.append((name, f, baud, 'OK' if ok else 'FALLA', slack, repr(text[:70]) if not ok else f'{len(lines)} lineas correctas'))
    print(rows[-1], flush=True)

print('\nRESUMEN')
for r in rows: print(r)
