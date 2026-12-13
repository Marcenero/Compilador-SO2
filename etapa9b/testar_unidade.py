import pathlib,subprocess,tempfile
HERE=pathlib.Path(__file__).resolve().parent
TOOLS=pathlib.Path(r'C:\intelFPGA_lite\19.1\modelsim_ase\win32aloem')
with tempfile.TemporaryDirectory(dir=HERE) as t:
 d=pathlib.Path(t)
 src=HERE/'experimental'
 commands=[[TOOLS/'vlib.exe','work'],[TOOLS/'vlog.exe','-sv','-work','work',src/'controle_slots.v',src/'quantum_condicional.v',src/'tb_controle_slots.v'],[TOOLS/'vsim.exe','-c','-lib','work','tb_controle_slots','-do','run -all; quit -f']]
 logs=[]
 for args in commands:
  p=subprocess.run([str(x) for x in args],cwd=d,capture_output=True,text=True,errors='replace',timeout=45)
  logs.append('COMANDO '+repr([str(x) for x in args])+'\n'+p.stdout+'\n'+p.stderr+'\nSAIDA '+str(p.returncode))
  (HERE/'unidade.log').write_text('\n'.join(logs),encoding='utf8')
  if p.returncode: raise SystemExit('FALHOU; ver unidade.log')
 if 'PASSOU unidade slots/quantum' not in logs[-1] or 'Errors: 0' not in logs[-1]: raise SystemExit('FALHOU; ver unidade.log')
 print('PASSOU teste unitario isolado de slots e quantum')
