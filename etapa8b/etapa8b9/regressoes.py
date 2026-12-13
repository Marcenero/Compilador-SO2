import pathlib,shutil,subprocess,sys,tempfile
HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent.parent
with tempfile.TemporaryDirectory(dir=HERE) as td:
 d=pathlib.Path(td)
 for pattern in ['*.c','*.h']:
  for f in ROOT.glob(pattern): shutil.copyfile(f,d/f.name)
 (d/'algoritmos').mkdir()
 for f in (ROOT/'algoritmos').glob('*.cm'): shutil.copyfile(f,d/'algoritmos'/f.name)
 shutil.copytree(ROOT/'etapa8a_auditoria',d/'etapa8a_auditoria')
 shutil.copytree(ROOT/'etapa8b',d/'etapa8b',ignore=shutil.ignore_patterns('etapa8b9','__pycache__'))
 logs=[]
 for args in [['etapa8b/etapa8b8/testar_8b8.py'],['etapa8b/etapa8b8/regressoes_8b8.py']]:
  p=subprocess.run([sys.executable]+args,cwd=d,capture_output=True,text=True,errors='replace',timeout=150)
  logs.append(f'{args} exit={p.returncode}\n{p.stdout}\n{p.stderr}')
  (HERE/'regressoes.log').write_text('\n'.join(logs),encoding='utf8')
  if p.returncode: raise SystemExit(f'FALHOU {args}')
  print('PASSOU',' '.join(args))
