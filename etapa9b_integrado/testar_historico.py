import pathlib,re,shutil,subprocess,tempfile
HERE=pathlib.Path(__file__).resolve().parent
FPGA=pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA')
TOOLS=pathlib.Path(r'C:\intelFPGA_lite\19.1\modelsim_ase\win32aloem')
qsf=FPGA/'ProcessadorMIPS_SOCompletoEtapa7'/'ProcessadorVerilog_SOCompletoEtapa7.qsf'
sources=[HERE/(qsf.parent/m.group(1)).resolve().relative_to(FPGA) for line in qsf.read_text().splitlines() if (m:=re.match(r'set_global_assignment -name VERILOG_FILE (.+)$',line))]
with tempfile.TemporaryDirectory(dir=HERE) as td:
 d=pathlib.Path(td); (d/'HDSimuladoVerilog').mkdir()
 shutil.copyfile(FPGA/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem',d/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem')
 cmds=[[TOOLS/'vlib.exe','work'],[TOOLS/'vlog.exe','-sv','-work','work']+sources+[FPGA/'Testes'/'teste_etapa6D3.v'],[TOOLS/'vsim.exe','-c','-lib','work','tb_etapa6D3','-do','run -all; quit -f']]
 logs=[]
 for cmd in cmds:
  p=subprocess.run([str(x) for x in cmd],cwd=d,capture_output=True,text=True,errors='replace',timeout=55)
  logs.append('COMMAND '+repr([str(x) for x in cmd])+'\n'+p.stdout+'\n'+p.stderr+'\nEXIT '+str(p.returncode))
  (HERE/'historico.log').write_text('\n'.join(logs),encoding='utf8')
  if p.returncode: raise SystemExit('FALHOU comando; ver historico.log')
 if 'TESTE 6D.3 PASSOU!' not in logs[-1] or 'Errors: 0' not in logs[-1]: raise SystemExit('FALHOU 6D3; ver historico.log')
 print('PASSOU 6D3 historico com RTL experimental')
