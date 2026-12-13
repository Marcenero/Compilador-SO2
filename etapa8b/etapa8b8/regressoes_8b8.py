import pathlib
import shutil
import subprocess
import sys
import tempfile

HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent.parent
with tempfile.TemporaryDirectory(dir=HERE) as td:
 d=pathlib.Path(td)
 for pattern in ['*.c','*.h']:
  for f in ROOT.glob(pattern): shutil.copyfile(f,d/f.name)
 (d/'algoritmos').mkdir()
 for f in (ROOT/'algoritmos').glob('*.cm'): shutil.copyfile(f,d/'algoritmos'/f.name)
 shutil.copytree(ROOT/'etapa8a_auditoria',d/'etapa8a_auditoria')
 shutil.copytree(ROOT/'etapa8b',d/'etapa8b',ignore=shutil.ignore_patterns('etapa8b8','__pycache__'))
 cmds=[['etapa8b/etapa8b7/gerar_casos.py']]
 for name in ['retorno','syscall','if_simples','if_else','laco','funcao']:
  cmds.append(['etapa8b/etapa8b7/simular.py',name])
 cmds += [['etapa8b/etapa8b7/simular_dois.py'],['etapa8b/etapa8b7/regressoes.py']]
 logs=[]
 for args in cmds:
  p=subprocess.run([sys.executable]+args,cwd=d,capture_output=True,text=True,errors='replace',timeout=110)
  logs.append(f'{args} exit={p.returncode}\n{p.stdout}\n{p.stderr}')
  (HERE/'regressoes_8b8.log').write_text('\n'.join(logs),encoding='utf8')
  if p.returncode: raise SystemExit(f'FALHOU {args}')
  print('PASSOU',' '.join(args))
