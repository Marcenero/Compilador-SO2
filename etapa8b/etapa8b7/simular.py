import pathlib
import re
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0,str(HERE.parent))
from criar_imagens import build
FPGA = pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA')
TOOLS = pathlib.Path(r'C:\intelFPGA_lite\19.1\modelsim_ase\win32aloem')
cases = {'retorno':(16,0,1,0), 'syscall':(16,12,0,38), 'if_simples':(16,7,0,35),
         'if_else':(16,9,0,35), 'laco':(17,6,0,35), 'funcao':(17,12,0,35)}
name = sys.argv[1]
addr, val, ret, op = cases[name]
with tempfile.TemporaryDirectory(dir=HERE) as td:
    d = pathlib.Path(td)
    words = (HERE/f'{name}.bin.txt').read_text().splitlines()
    assert 0 < len(words) <= 64
    (d/'programa.bin').write_text('\n'.join(words)+'\n',encoding='ascii')
    historical = (FPGA/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem').read_text().splitlines()
    assert [int(x,2) for x in historical[:4]] == [1,0,128,141]
    ram_old = historical[128:269]
    segments = []
    for pos, content in [(0,ram_old[:64]),(64,words),(64+len(words),ram_old[64+len(words):])]:
        if content:
            path=d/f's{pos}.txt'; path.write_text('\n'.join(content)+'\n',encoding='ascii'); segments.append((pos,path))
    ram, hd = build(segments,0,128)
    assert ram[:64] == ram_old[:64] and ram[64+len(words):] == ram_old[64+len(words):]
    (d/'hd_teste.mem').write_text('\n'.join(hd)+'\n',encoding='ascii')
    qsf = FPGA/'ProcessadorMIPS_SOCompletoEtapa7'/'ProcessadorVerilog_SOCompletoEtapa7.qsf'
    sources=[(qsf.parent/m.group(1)).resolve() for line in qsf.read_text().splitlines() if (m:=re.match(r'set_global_assignment -name VERILOG_FILE (.+)$',line))]
    commands=[[TOOLS/'vlib.exe','work'],[TOOLS/'vlog.exe','-sv','-work','work']+sources+[HERE/'tb_8b7.v'],
              [TOOLS/'vsim.exe','-c','-lib','work','tb_8b7',f'+len={len(words)}',f'+addr={addr}',f'+val={val}',f'+ret={ret}',f'+op={op}','-do','run -all; quit -f']]
    logs=[]
    for args in commands:
        p=subprocess.run([str(x) for x in args],cwd=d,capture_output=True,text=True,errors='replace',timeout=55)
        logs.append('COMMAND '+repr([str(x) for x in args])+'\n'+p.stdout+'\n'+p.stderr+f'\nEXIT {p.returncode}')
        (HERE/f'{name}.log').write_text('\n'.join(logs),encoding='utf8')
        if p.returncode: raise SystemExit(f'FALHOU {name}: {args[0]}')
    if 'TESTE 8B7 PASSOU' not in logs[-1] or 'Errors: 0' not in logs[-1]:
        raise SystemExit(f'FALHOU {name}: ver log')
    print('PASSOU',name)
