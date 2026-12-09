#!/usr/bin/env python3
"""Revisa cada lectura del MappedSPIFlash en un VCD: compara la palabra que recibe el CPU (rdata)
con la palabra real del firmware (binario SIN fix_shift) en esa direccion.
Uso: analizar_tx.py sim.vcd firmware.bin firmware.lst"""
import sys, re, collections
vcd, binf, lstf = sys.argv[1:4]
img = open(binf, 'rb').read()
dis = {}
for l in open(lstf):
    m = re.match(r'\s*([0-9a-f]+):\s+([0-9a-f]{8})\s+(.*)', l)
    if m: dis[int(m.group(1), 16)] = m.group(3).split('#')[0].strip()
F = 'tt_um_femto_TB.uut.femto0.'
want = {'rbusy': F+'mapped_spi_flash.rbusy', 'wa': F+'mapped_spi_flash.word_address',
        'rdata': F+'mapped_spi_flash.rdata', 'st': F+'CPU.state', 'txd': 'tt_um_femto_TB.TXD'}
ids = collections.defaultdict(list); scope = []
f = open(vcd, errors='replace')
for line in f:
    t = line.split()
    if not t: continue
    if t[0] == '$scope': scope.append(t[2])
    elif t[0] == '$upscope': scope.pop()
    elif t[0] == '$var':
        full = '.'.join(scope + [t[4]])
        for k, n in want.items():
            if full == n: ids[t[3]].append(k)
    elif t[0] == '$enddefinitions': break
val = {k: 'x' for k in want}; txs = []; cur = None; now = 0; pend = []
def flush():
    global cur
    prev = dict(val)
    for k, v in pend: val[k] = v
    if prev['rbusy'] != '1' and val['rbusy'] == '1':
        cur = {'t': now, 'wa': val['wa'], 'st': prev['st'] if prev['st'] not in ('x',) else val['st']}
    if prev['rbusy'] == '1' and val['rbusy'] == '0' and cur:
        cur['rdata'] = val['rdata']; txs.append(cur); cur = None
    pend.clear()
for line in f:
    if not line.strip(): continue
    c = line[0]
    if c == '#':
        flush(); now = int(line[1:]); continue
    if c == 'b':
        v, code = line[1:].split()
    elif c in '01xz':
        v, code = c, line[1:].strip()
    else: continue
    for k in ids.get(code, []): pend.append((k, v))
flush()
def hx(b):
    try: return int(b, 2)
    except: return None
bad = []; n = collections.Counter(); prev_fetch = None
print(f"{'#':>4} {'t[us]':>9} {'tipo':>6} {'dir':>6} {'recibido':>10} {'esperado':>10}  instruccion en esa direccion / anterior")
for i, tx in enumerate(txs):
    addr = (hx(tx['wa']) or 0) * 4
    st = hx(tx['st'])
    kind = 'fetch' if st == 1 else ('LOAD' if st == 4 else f'st{st}')
    got = hx(tx['rdata']); exp = int.from_bytes(img[addr:addr+4], 'little') if addr + 4 <= len(img) else None
    ok = (got == exp)
    n[(kind, ok)] += 1
    ins = dis.get(addr, '-') if kind == 'fetch' else f"dato; lo pidio: {dis.get(prev_fetch, '-')}"
    if not ok or i < 3:
        print(f"{i:>4} {tx['t']/1e6:9.3f} {kind:>6} {addr:6X} {('%08X'%got) if got is not None else 'xxxxxxxx':>10} {('%08X'%exp) if exp is not None else '-':>10}  {'OK ' if ok else 'MAL'} {ins}")
    if kind == 'fetch': prev_fetch = addr
print('resumen:', dict(n), ' transacciones:', len(txs))
