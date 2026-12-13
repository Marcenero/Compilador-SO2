import pathlib
import re
import subprocess
import sys
import tempfile

HERE=pathlib.Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent))
from criar_imagens import build
FPGA=pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA')
TOOLS=pathlib.Path(r'C:\intelFPGA_lite\19.1\modelsim_ase\win32aloem')
with tempfile.TemporaryDirectory(dir=HERE) as td:
 d=pathlib.Path(td)
 p0=(HERE.parent/'etapa8b6'/'programa_64.bin.txt').read_text().splitlines()
 p1=(HERE/'segundo.bin.txt').read_text().splitlines()
 assert len(p0)==len(p1)==8
 # Auditoria estrita: apenas store direto, SP inicializado sem uso, sem acesso indireto.
 for program, addr in [(p0,16),(p1,17)]:
  values=[int(w,2) for w in program]
  assert [w>>26 for w in values]==[17,31,17,17,0,24,19,35]
  assert values[6]&0xfffff==addr
 old=(FPGA/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem').read_text().splitlines()[128:269]
 segments=[]
 for pos,words in [(0,old[:64]),(64,p0),(72,old[72:128]),(128,p1),(136,old[136:141])]:
  path=d/f's{pos}'; path.write_text('\n'.join(words)+'\n',encoding='ascii'); segments.append((pos,path))
 ram,hd=build(segments,0,128)
 assert ram[:64]==old[:64] and ram[72:128]==old[72:128] and ram[136:]==old[136:]
 (d/'p0.bin').write_text('\n'.join(p0)+'\n',encoding='ascii'); (d/'p1.bin').write_text('\n'.join(p1)+'\n',encoding='ascii')
 (d/'hd_teste.mem').write_text('\n'.join(hd)+'\n',encoding='ascii')
 qsf=FPGA/'ProcessadorMIPS_SOCompletoEtapa7'/'ProcessadorVerilog_SOCompletoEtapa7.qsf'
 sources=[(qsf.parent/m.group(1)).resolve() for line in qsf.read_text().splitlines() if (m:=re.match(r'set_global_assignment -name VERILOG_FILE (.+)$',line))]
 commands=[[TOOLS/'vlib.exe','work'],[TOOLS/'vlog.exe','-sv','-work','work']+sources+[HERE/'tb_dois.v'],[TOOLS/'vsim.exe','-c','-lib','work','tb_dois','-do','run -all; quit -f']]
 log=[]
 for args in commands:
  p=subprocess.run([str(x) for x in args],cwd=d,capture_output=True,text=True,errors='replace',timeout=55)
  log.append('COMMAND '+repr([str(x) for x in args])+'\n'+p.stdout+'\n'+p.stderr+f'\nEXIT {p.returncode}')
  (HERE/'dois.log').write_text('\n'.join(log),encoding='utf8')
  if p.returncode: raise SystemExit('FALHOU dois; consulte log')
 if 'TESTE DOIS PASSOU' not in log[-1] or 'Errors: 0' not in log[-1]: raise SystemExit('FALHOU dois; consulte log')
 print('PASSOU dois C- com RAM de dados distinta e sem uso de pilha')
