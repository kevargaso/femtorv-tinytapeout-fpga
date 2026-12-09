import subprocess, re, glob, os
A='analizar_tx.py'
rows=[]
for s in sorted(glob.glob('*.S')):
    p=s[:-2]
    m={l.split()[2]:int(l.split()[0],16) for l in open(f'{p}.marcas')}
    antes, despues = m['marca_antes'], m['marca_despues']
    res={}
    for tag in ('chip','fix'):
        vcd=f'run_{tag}_{p}/tt_um_femto_TB.vcd'
        out=subprocess.run(['python3',A,vcd,f'{p}.bin',f'{p}.lst'],capture_output=True,text=True).stdout.splitlines()
        bad=[l for l in out if ' MAL ' in l]
        # ignorar las 2 fallas del arranque (antes de la zona de prueba)
        bad_zone=[l for l in bad if int(l.split()[3],16) >= antes or l.split()[2]=='LOAD' and float(l.split()[1])>20]
        summ=[l for l in out if l.startswith('resumen')][0]
        if not bad_zone: res[tag]='OK'
        else:
            f=bad_zone[0].split()
            res[tag]=f"FALLA: {f[2]} @0x{f[3]} (recibe {f[4]}, era {f[5]})"
    rows.append((p,res['chip'],res['fix']))
w=max(len(r[0]) for r in rows)
for p,c,f in rows: print(f"{p:<{w}}  CHIP: {c:<52} CORREGIDO: {f}")
