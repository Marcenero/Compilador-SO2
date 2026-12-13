import pathlib
import shutil
import subprocess
import tempfile

HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent.parent
def call(args,cwd):
 return subprocess.run([str(x) for x in args],cwd=cwd,text=True,capture_output=True,errors='replace')
def require(args,cwd):
 p=call(args,cwd)
 if p.returncode: raise RuntimeError(f'{args}\n{p.stdout}\n{p.stderr}')
 return p
with tempfile.TemporaryDirectory(dir=HERE) as td:
 d=pathlib.Path(td); base=d/'base'; base.mkdir()
 for f in ['lex.yy.c','cminus.tab.h','code_generator.c','code_generator.h','geradorAssembly.h','geradorBinario.c','geradorBinario.h']:
  shutil.copyfile(ROOT/f,base/f)
 for src,dst in [('cminus.pre.tab.c','cminus.tab.c'),('parser_context.pre.c','parser_context.c'),('parser_context.pre.h','parser_context.h'),('geradorAssembly.pre.c','geradorAssembly.c')]:
  shutil.copyfile(HERE/src,base/dst)
 files=['lex.yy.c','cminus.tab.c','parser_context.c','code_generator.c','geradorAssembly.c','geradorBinario.c']
 current=d/'current.exe'; baseline=d/'baseline.exe'; assembler=d/'montar.exe'
 for exe,root in [(baseline,base),(current,ROOT)]:
  require(['gcc','-Wall','-Wno-unused-function','-g','-I',root,'-o',exe]+[root/f for f in files],d)
 require(['gcc','-Wall','-I',ROOT,HERE.parent/'montar.c',ROOT/'geradorBinario.c','-o',assembler],d)
 for source in sorted((ROOT/'algoritmos').glob('*.cm')):
  for options in [['--profile','user'],['--profile','user','--so-exit']]:
   results=[]
   for exe in [baseline,current]:
    require([exe]+options+[source],d)
    results.append([(d/f).read_bytes() for f in ['codigo_intermediario.txt','assembly_customizado.txt','codigo_binario.txt']])
   assert results[0]==results[1],(source,options)
 print('PASSOU dez programas: tres arquivos identicos a 8B.8 com e sem --so-exit')
 for args in [['--data-slot'],['--data-slot','p2'],['--data-slot','p0','--data-slot','p1'],['--profile','bios','--data-slot','p0']]:
  sentinel=d/'codigo_binario.txt'; sentinel.write_bytes(b'nao sobrescrever')
  p=call([current]+args,d); assert p.returncode!=0 and sentinel.read_bytes()==b'nao sobrescrever',args
 print('PASSOU configuracoes invalidas')
 bad=[('vetor','void main(void) { int a[2]; a[0] = 1; }'),
      ('limite','void main(void) { '+''.join(f'int v{i}; ' for i in range(57))+' }'),
      ('parametros','int f('+','.join(f'int a{i}' for i in range(9))+') { return a0; } void main(void) { int x; x=f(1,2,3,4,5,6,7,8,9); }')]
 for name,text in bad:
  source=d/f'{name}.cm'; source.write_text(text,encoding='ascii')
  p=call([current,'--so-exit','--data-slot','p0',source],d)
  assert p.returncode!=0, (name,p.stdout,p.stderr)
  print('PASSOU rejeicao',name)
 for slot,origin in [('p0',64),('p1',128)]:
  require([current,'--profile','user','--so-exit','--data-slot',slot,HERE/f'{slot}.cm'],d)
  asm=(d/'assembly_customizado.txt').read_text(encoding='utf8')
  for fragment in (['loadIM t61 95','store t0 0','mem[8]','mem[9]'] if slot=='p0' else ['loadIM t61 191','store t0 96','mem[104]','mem[105]']): assert fragment in asm,(slot,fragment,asm)
  shutil.copyfile(d/'assembly_customizado.txt',HERE/f'{slot}.asm')
  require([assembler,origin,d/'assembly_customizado.txt',d/'p.bin'],d)
  words=(d/'p.bin').read_text().splitlines(); assert len(words)<=64
  shutil.copyfile(d/'p.bin',HERE/f'{slot}.bin.txt')
  print('PASSOU',slot,'palavras',len(words))
