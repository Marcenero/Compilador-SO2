import pathlib
import re
import shutil
import subprocess
import tempfile
import sys
from criar_imagens import build

ROOT = pathlib.Path(__file__).resolve().parent
FPGA = pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA')
QSF = FPGA/'ProcessadorMIPS_SOCompletoEtapa7'/'ProcessadorVerilog_SOCompletoEtapa7.qsf'
TOOLS = pathlib.Path(r'C:\intelFPGA_lite\19.1\modelsim_ase\win32aloem')
sources = [str((QSF.parent/m.group(1)).resolve()) for line in QSF.read_text().splitlines() if (m := re.match(r'set_global_assignment -name VERILOG_FILE (.+)$', line))]
sources.append(str(FPGA/'Testes'/'teste_etapa6D3.v'))
with tempfile.TemporaryDirectory(dir=ROOT) as t:
    d = pathlib.Path(t)
    (d/'HDSimuladoVerilog').mkdir()
    historical = FPGA/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem'
    target = d/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem'
    generated = '--gerada' in sys.argv
    if generated:
        lines = historical.read_text().splitlines()
        assert [int(x, 2) for x in lines[:4]] == [1, 0, 128, 141]
        segments = []
        for start, end in [(0, 64), (64, 128), (128, 141)]:
            part = d/f'segmento_{start}.txt'
            part.write_text('\n'.join(lines[128+start:128+end])+'\n', encoding='ascii')
            segments.append((start, part))
        ram, hd = build(segments, 0, 128)
        assert hd == lines[:len(hd)]
        target.write_text('\n'.join(hd)+'\n', encoding='ascii')
    else:
        shutil.copyfile(historical, target)
    log = []
    for command in [[str(TOOLS/'vlib.exe'), 'work'], [str(TOOLS/'vlog.exe'), '-sv', '-work', 'work'] + sources, [str(TOOLS/'vsim.exe'), '-c', '-lib', 'work', 'tb_etapa6D3', '-do', 'run -all; quit -f']]:
        try:
            p = subprocess.run(command, cwd=d, capture_output=True, text=True, errors='replace', timeout=55)
        except subprocess.TimeoutExpired as e:
            log.append('TIMEOUT: '+str(command[0]))
            (ROOT/('modelsim_6d3_gerada.log' if generated else 'modelsim_6d3.log')).write_text('\n'.join(log), encoding='utf8')
            raise SystemExit('Simulacao bloqueada: timeout') from e
        log.append('COMMAND: '+repr(command)+'\n'+p.stdout+'\n'+p.stderr+'\nEXIT: '+str(p.returncode))
        (ROOT/('modelsim_6d3_gerada.log' if generated else 'modelsim_6d3.log')).write_text('\n'.join(log), encoding='utf8')
        if p.returncode != 0:
            raise SystemExit('Falha: '+str(command[0]))
    assert 'TESTE 6D.3 PASSOU!' in log[-1], 'Mensagem de sucesso ausente; consulte modelsim_6d3.log'
    print('PASSOU teste_etapa6D3 original com imagem', 'reconstruida' if generated else 'historica copiada')
