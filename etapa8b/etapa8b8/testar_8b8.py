import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent.parent
FPGA=pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA')
TOOLS=pathlib.Path(r'C:\intelFPGA_lite\19.1\modelsim_ase\win32aloem')
sys.path.insert(0,str(HERE.parent))
from criar_imagens import build

def run(args,cwd):
 p=subprocess.run([str(x) for x in args],cwd=cwd,capture_output=True,text=True,errors='replace',timeout=55)
 if p.returncode: raise RuntimeError(f'{args}\n{p.stdout}\n{p.stderr}')
 return p.stdout+p.stderr

with tempfile.TemporaryDirectory(dir=HERE) as td:
 d=pathlib.Path(td)
 sources=['lex.yy.c','cminus.tab.c','parser_context.c','code_generator.c','geradorAssembly.c','geradorBinario.c']
 compiler,baseline,assembler=d/'compiler.exe',d/'baseline.exe',d/'montar.exe'
 run(['gcc','-Wall','-Wno-unused-function','-g','-o',compiler]+[ROOT/f for f in sources],d)
 basefiles=[ROOT/'lex.yy.c',HERE/'cminus_pre_8b8.tab.c',ROOT/'parser_context.c',ROOT/'code_generator.c',HERE/'geradorAssembly_pre_8b8.c',ROOT/'geradorBinario.c']
 run(['gcc','-Wall','-Wno-unused-function','-g','-I',ROOT,'-o',baseline]+basefiles,d)
 run(['gcc','-Wall','-I',ROOT,HERE.parent/'montar.c',ROOT/'geradorBinario.c','-o',assembler],d)
 for source in sorted((ROOT/'algoritmos').glob('*.cm')):
  outputs=[]
  for exe in [baseline,compiler]:
   run([exe,'--profile','user',source],d)
   outputs.append([(d/x).read_bytes() for x in ['codigo_intermediario.txt','assembly_customizado.txt','codigo_binario.txt']])
  assert outputs[0]==outputs[1],source
 print('PASSOU 8B8-08: dez programas, tres arquivos identicos a base pre-8B8')
 for opts in [['--so-exit','--so-exit'],['--profile','bios','--so-exit'],['--profile','kernel','--so-exit'],['--profile','invalido','--so-exit'],['--so-exit=1'],['--profile']]:
  out=d/'codigo_binario.txt'; out.write_bytes(b'sentinel')
  p=subprocess.run([str(compiler)]+opts,cwd=d,capture_output=True)
  assert p.returncode!=0 and out.read_bytes()==b'sentinel',opts
 print('PASSOU 8B8-10: opcoes invalidas rejeitadas sem sobrescrita')
 qsf=FPGA/'ProcessadorMIPS_SOCompletoEtapa7'/'ProcessadorVerilog_SOCompletoEtapa7.qsf'
 rtl=[(qsf.parent/m.group(1)).resolve() for line in qsf.read_text().splitlines() if (m:=re.match(r'set_global_assignment -name VERILOG_FILE (.+)$',line))]
 run([TOOLS/'vlib.exe','work'],d)
 run([TOOLS/'vlog.exe','-sv','-work','work']+rtl+[HERE/'tb_8b8.v'],d)
 old=(FPGA/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem').read_text().splitlines()
 assert [int(x,2) for x in old[:4]]==[1,0,128,141]
 orig=old[128:269]
 # name, expected t62, check t62, minimum auxiliary jumpR, explicit return jump, data address, value
 cases=[('retorno',12,1,0,1,-1,0),('voidmain',0,0,0,0,16,12),('voidret',0,0,0,1,-1,0),('funcao',12,1,1,1,-1,0),
        ('cond_true',12,1,0,1,-1,0),('cond_false',33,1,0,1,-1,0),('main_primeiro',0,0,0,0,16,5),('aninhado',7,1,2,1,-1,0)]
 for name,value,tem,jumpr,jump,memaddr,memval in cases:
  run([baseline,'--profile','user',HERE/f'{name}.cm'],d)
  shutil.copyfile(d/'assembly_customizado.txt',HERE/f'{name}.anterior.asm')
  run([compiler,'--profile','user','--so-exit',HERE/f'{name}.cm'],d)
  asm=(d/'assembly_customizado.txt').read_text(encoding='utf8')
  assert asm.count('_so_exit_main:')==1 and asm.count('syscall 4')==1
  if jump: assert 'jump _so_exit_main' in asm
  if jumpr: assert 'jumpR t63' in asm
  if name=='main_primeiro': assert asm.index('_so_exit_main:\nsyscall 4')<asm.index('depois:')
  shutil.copyfile(d/'assembly_customizado.txt',HERE/f'{name}.asm')
  run([assembler,'64',d/'assembly_customizado.txt',d/'programa.bin'],d)
  words=(d/'programa.bin').read_text().splitlines(); assert 0<len(words)<=64
  values=[int(w,2) for w in words]
  assert values.count(0x98000004)==1
  epc=64+values.index(0x98000004)
  if jump: assert any(w>>26==31 and (w&0x3ffffff)==epc for w in values)
  shutil.copyfile(d/'programa.bin',HERE/f'{name}.bin.txt')
  seg=[]
  for pos,part in [(0,orig[:64]),(64,words),(64+len(words),orig[64+len(words):])]:
   if part:
    p=d/f's{pos}'; p.write_text('\n'.join(part)+'\n',encoding='ascii'); seg.append((pos,p))
  ram,hd=build(seg,0,128)
  assert ram[:64]==orig[:64] and ram[64+len(words):]==orig[64+len(words):]
  (d/'hd_8b8.mem').write_text('\n'.join(hd)+'\n',encoding='ascii')
  args=[TOOLS/'vsim.exe','-c','-lib','work','tb_8b8',f'+len={len(words)}',f'+epc={epc}',f'+valor={value}',f'+tem={tem}',f'+jumpr={jumpr}',f'+jump={jump}',f'+memaddr={memaddr}',f'+memval={memval}','-do','run -all; quit -f']
  sim=run(args,d)
  (HERE/f'{name}.log').write_text(sim,encoding='utf8')
  assert 'PASSOU 8B8' in sim and 'Errors: 0' in sim, f'{name}\n{sim}'
  print(f'PASSOU {name}: syscall em PC={epc}, valor={value if tem else "void"}')
