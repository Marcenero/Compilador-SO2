import pathlib,re,subprocess,sys,tempfile
HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent
FPGA=pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA')
TOOLS=pathlib.Path(r'C:\intelFPGA_lite\19.1\modelsim_ase\win32aloem')
sys.path.insert(0,str(ROOT/'etapa8b'))
from criar_imagens import build
def word(n): return format(n,'032b')
cfg=lambda mask: word((40<<26)|mask)
start=word((45<<26)|64)
nop=word(34<<26); syscall=word((38<<26)|4)
c0=(ROOT/'etapa8b'/'etapa8b9'/'p0.bin.txt').read_text().splitlines()
c1=(ROOT/'etapa8b'/'etapa8b9'/'p1.bin.txt').read_text().splitlines()
short=[nop,nop,nop,nop,syscall]
usercfg=[cfg(3),word((17<<26)|12),word((19<<26)|9),syscall]
cases=[
 ('p0',1,c0,c1,1,0,0,0,0,0,12,-1),
 ('p1',2,c0,c1,1,1,0,0,0,0,-1,18),
 ('ambos',3,c0,c1,1,0,0,0,0,0,12,18),
 ('p0_termina',3,short,c1,1,0,0,0,1,0,-1,18),
 ('p1_termina',3,c0,short,1,1,0,0,0,0,12,-1),
 ('mascara_zero',1,c0,c1,1,0,1,0,0,0,12,-1),
 ('mascara_larga',1,c0,c1,1,0,1,0,0,0,12,-1),
 ('usuario_tenta',1,usercfg,c1,1,0,0,1,0,0,12,-1),
 ('kernel_inseguro',3,c0,c1,1,0,0,0,0,1,12,18),
 ('segunda_rodada',3,c0,c1,2,0,0,0,0,0,12,18),
]
qsf=FPGA/'ProcessadorMIPS_SOCompletoEtapa7'/'ProcessadorVerilog_SOCompletoEtapa7.qsf'
sources=[HERE/(qsf.parent/m.group(1)).resolve().relative_to(FPGA) for line in qsf.read_text().splitlines() if (m:=re.match(r'set_global_assignment -name VERILOG_FILE (.+)$',line))]
historical=(FPGA/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem').read_text().splitlines()
assert [int(x,2) for x in historical[:4]]==[1,0,128,141]
old=historical[128:269]
with tempfile.TemporaryDirectory(dir=HERE) as td:
 d=pathlib.Path(td)
 commands=[[TOOLS/'vlib.exe','work'],[TOOLS/'vlog.exe','-sv','-work','work']+sources+[HERE/'tb_9b.v']]
 for cmd in commands:
  p=subprocess.run([str(x) for x in cmd],cwd=d,capture_output=True,text=True,errors='replace',timeout=55)
  if p.returncode: raise SystemExit(p.stdout+'\n'+p.stderr)
 for name,mask,p0,p1,rounds,first,invalid,user,irqhalt,unsafe,r0,r1 in cases:
  kernel=old[:64]
  if invalid: kernel[:4]=[cfg(4 if name=='mascara_larga' else 0),start,cfg(1),start]
  else: kernel[:2]=[cfg(mask),start]
  if rounds==2: kernel[32:34]=[cfg(1),start]
  if unsafe: kernel[40]=cfg(3)
  segments=[]
  for pos,words in [(0,kernel),(64,p0),(64+len(p0),old[64+len(p0):128]),(128,p1)]:
   if words:
    f=d/f's{pos}.txt'; f.write_text('\n'.join(words)+'\n',encoding='ascii'); segments.append((pos,f))
  ram,hd=build(segments,0,128)
  for n,w in [('p0.bin',p0),('p1.bin',p1),('hd_teste.mem',hd)]: (d/n).write_text('\n'.join(w)+'\n',encoding='ascii')
  cmd=[TOOLS/'vsim.exe','-c','-lib','work','tb_9b',f'+l0={len(p0)}',f'+l1={len(p1)}',f'+mask={mask}',f'+rounds={rounds}',f'+first={first}',f'+invalid={invalid}',f'+user={user}',f'+irqhalt={irqhalt}',f'+unsafe={unsafe}',f'+r0={r0}',f'+r1={r1}','-do','run -all; quit -f']
  p=subprocess.run([str(x) for x in cmd],cwd=d,capture_output=True,text=True,errors='replace',timeout=55)
  log='COMMAND '+repr([str(x) for x in cmd])+'\n'+p.stdout+'\n'+p.stderr+'\nEXIT '+str(p.returncode)
  (HERE/f'{name}.log').write_text(log,encoding='utf8')
  if p.returncode or 'PASSOU 9B' not in log or 'Errors: 0' not in log: raise SystemExit(f'FALHOU {name}: ver {name}.log')
  print('PASSOU',name,flush=True)
