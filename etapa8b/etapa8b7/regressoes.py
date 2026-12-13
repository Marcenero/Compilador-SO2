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
 shutil.copytree(ROOT/'etapa8b',d/'etapa8b',ignore=shutil.ignore_patterns('etapa8b7','__pycache__'))
 cmds=[('8B.6 completa',['etapa8b/etapa8b6/executar_8b6.py']),('8A 8B e 6D.3',['etapa8b/etapa8b6/regressoes_8b6.py'])]
 logs=[]
 for label,args in cmds:
  p=subprocess.run([sys.executable]+args,cwd=d,capture_output=True,text=True,errors='replace',timeout=90)
  logs.append(f'[{label}] exit={p.returncode}\n{p.stdout}\n{p.stderr}')
  (HERE/'regressoes.log').write_text('\n'.join(logs),encoding='utf8')
  if p.returncode: raise SystemExit(f'FALHOU {label}')
  print('PASSOU',label)
