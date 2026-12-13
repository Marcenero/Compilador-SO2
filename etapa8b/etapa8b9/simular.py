import pathlib,re,subprocess,sys,tempfile
HERE=pathlib.Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent))
from criar_imagens import build
FPGA=pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA')
TOOLS=pathlib.Path(r'C:\intelFPGA_lite\19.1\modelsim_ase\win32aloem')
with tempfile.TemporaryDirectory(dir=HERE) as td:
 d=pathlib.Path(td)
 p0=(HERE/'p0.bin.txt').read_text().splitlines(); p1=(HERE/'p1.bin.txt').read_text().splitlines()
 assert len(p0)==len(p1)==27
 raw=(FPGA/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem').read_text().splitlines()
 assert [int(x,2) for x in raw[:4]]==[1,0,128,141]
 old=raw[128:269]
 # P1 agora termina em 154; expandir imagem e manter 0..63 e 91..127.
 segments=[]
 for pos,words in [(0,old[:64]),(64,p0),(91,old[91:128]),(128,p1)]:
  f=d/f's{pos}'; f.write_text('\n'.join(words)+'\n',encoding='ascii'); segments.append((pos,f))
 ram,hd=build(segments,0,128)
 assert len(ram)==155 and ram[:64]==old[:64] and ram[91:128]==old[91:128]
 for name,data in [('p0.bin',p0),('p1.bin',p1),('hd_8b9.mem',hd)]: (d/name).write_text('\n'.join(data)+'\n',encoding='ascii')
 qsf=FPGA/'ProcessadorMIPS_SOCompletoEtapa7'/'ProcessadorVerilog_SOCompletoEtapa7.qsf'
 sources=[(qsf.parent/m.group(1)).resolve() for line in qsf.read_text().splitlines() if (m:=re.match(r'set_global_assignment -name VERILOG_FILE (.+)$',line))]
 commands=[[TOOLS/'vlib.exe','work'],[TOOLS/'vlog.exe','-sv','-work','work']+sources+[HERE/'tb_8b9.v'],[TOOLS/'vsim.exe','-c','-lib','work','tb_8b9','-do','run -all; quit -f']]
 logs=[]
 for args in commands:
  p=subprocess.run([str(x) for x in args],cwd=d,capture_output=True,text=True,errors='replace',timeout=55)
  logs.append('COMMAND '+repr([str(x) for x in args])+'\n'+p.stdout+'\n'+p.stderr+f'\nEXIT {p.returncode}')
  (HERE/'modelsim_8b9.log').write_text('\n'.join(logs),encoding='utf8')
  if p.returncode: raise SystemExit('FALHOU comando; consulte modelsim_8b9.log')
 if 'PASSOU 8B9:' not in logs[-1] or 'Errors: 0' not in logs[-1]: raise SystemExit('FALHOU simulacao; consulte modelsim_8b9.log')
 print('PASSOU dois processos com funcoes, pilhas, IRQ/ERET e observacao de RAM')
