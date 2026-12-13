import pathlib,sys,tempfile
HERE=pathlib.Path(__file__).resolve().parent
ROOT=HERE.parent
FPGA=pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA')
sys.path.insert(0,str(ROOT/'etapa8b'))
from criar_imagens import build
old=(FPGA/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem').read_text().splitlines()[128:269]
p0=(ROOT/'etapa8b'/'etapa8b9'/'p0.bin.txt').read_text().splitlines()
p1=(ROOT/'etapa8b'/'etapa8b9'/'p1.bin.txt').read_text().splitlines()
kernel=old[:64]; kernel[:2]=[format((40<<26)|3,'032b'),format((45<<26)|64,'032b')]
with tempfile.TemporaryDirectory(dir=HERE) as td:
 d=pathlib.Path(td); segments=[]
 for pos,words in [(0,kernel),(64,p0),(64+len(p0),old[64+len(p0):128]),(128,p1)]:
  f=d/f's{pos}'; f.write_text('\n'.join(words)+'\n',encoding='ascii'); segments.append((pos,f))
 ram,hd=build(segments,0,128)
 for name,words in [('ram_ambos_experimental.mem',ram),('hd_ambos_experimental.mem',hd)]:
  path=HERE/name
  if path.exists() and path.read_text(encoding='ascii').splitlines()!=words: raise SystemExit('Saida ja existe e difere: '+str(path))
  if not path.exists(): path.write_text('\n'.join(words)+'\n',encoding='ascii')
 print('Imagem experimental criada/conferida: CONFIG_SLOTS 3; INICIAR_USUARIO; P0/P1 C-')
