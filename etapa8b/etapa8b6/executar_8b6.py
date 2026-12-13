import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
FPGA = pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA')
TOOLS = pathlib.Path(r'C:\intelFPGA_lite\19.1\modelsim_ase\win32aloem')
sys.path.insert(0, str(HERE.parent))
from criar_imagens import build

def command(args, cwd):
    p = subprocess.run([str(x) for x in args], cwd=cwd, text=True, capture_output=True, errors='replace', timeout=55)
    if p.returncode:
        raise RuntimeError(f'Falhou {args}:\n{p.stdout}\n{p.stderr}')
    return p.stdout + p.stderr

with tempfile.TemporaryDirectory(dir=HERE) as td:
    d = pathlib.Path(td)
    compiler = d/'compiler.exe'
    srcs = ['lex.yy.c', 'cminus.tab.c', 'parser_context.c', 'code_generator.c', 'geradorAssembly.c', 'geradorBinario.c']
    command(['gcc', '-Wall', '-Wno-unused-function', '-g', '-o', compiler] + [ROOT/x for x in srcs], d)
    log = command([compiler, '--profile', 'user', HERE/'calculo.cm'], d)
    assert (d/'codigo_binario.txt').is_file(), log
    asm = (d/'assembly_customizado.txt').read_text(encoding='utf8')
    assert asm == ('loadIM t61 155\njump main\nmain:\n# LOCAL resultado reservado em mem[16]\n'
                   'loadIM t0 7\nloadIM t1 5\nadd t3 t0 t1\nmove t0 t3\nstore t0 16\n# fim de funcao\nhalt\n'), asm
    check_return = d/'return_check'
    check_return.mkdir()
    command([compiler, '--profile', 'user', HERE/'retorno_main.cm'], check_return)
    return_asm = (check_return/'assembly_customizado.txt').read_text(encoding='utf8')
    assert 'jumpR t63\n' in return_asm and return_asm.endswith('halt\n'), return_asm
    (d/'retorno_main.asm').write_text(return_asm, encoding='utf8')
    print('PASSOU T8B6-01: compilacao C- user e auditoria do Assembly')
    assembler = d/'montar.exe'
    command(['gcc', '-Wall', '-I', ROOT, HERE.parent/'montar.c', ROOT/'geradorBinario.c', '-o', assembler], d)
    command([assembler, '64', d/'assembly_customizado.txt', d/'programa_64.bin.txt'], d)
    words = (d/'programa_64.bin.txt').read_text().splitlines()
    expected = [0x47d0009b, 0x7c000042, 0x44000007, 0x44100005,
                0x00300100, 0x6000c000, 0x4c000010, 0x8c000000]
    assert [int(x, 2) for x in words] == expected
    assert 64 + len(words) <= 128
    print('PASSOU T8B6-02/03: oito palavras auditadas em 64..71; jump main=66; sem sobreposicao')
    original = (FPGA/'HDSimuladoVerilog'/'hd_etapa6D3_encerramento.mem').read_text().splitlines()
    assert [int(x, 2) for x in original[:4]] == [1, 0, 128, 141]
    old = original[128:128+141]
    for name, data in [('kernel.txt', old[:64]), ('restante.txt', old[72:])]:
        (d/name).write_text('\n'.join(data)+'\n', encoding='ascii')
    ram, hd = build([(0, d/'kernel.txt'), (64, d/'programa_64.bin.txt'), (72, d/'restante.txt')], 0, 128)
    assert len(ram) == 141 and ram[:64] == old[:64] and ram[72:] == old[72:] and ram[64:72] == words
    assert [int(x, 2) for x in hd[:5]] == [1, 0, 128, 141, 0] and hd[128:] == ram
    (d/'ram_8b6.mem').write_text('\n'.join(ram)+'\n', encoding='ascii')
    (d/'hd_8b6.mem').write_text('\n'.join(hd)+'\n', encoding='ascii')
    print('PASSOU T8B6-04: so RAM[64..71] substituida; metadados e copia verificados')
    qsf = FPGA/'ProcessadorMIPS_SOCompletoEtapa7'/'ProcessadorVerilog_SOCompletoEtapa7.qsf'
    sources = [(qsf.parent/m.group(1)).resolve() for line in qsf.read_text().splitlines() if (m := re.match(r'set_global_assignment -name VERILOG_FILE (.+)$', line))]
    vlog = command([TOOLS/'vlib.exe', 'work'], d)
    vlog += command([TOOLS/'vlog.exe', '-sv', '-work', 'work'] + sources + [HERE/'tb_cminus_8b6.v'], d)
    sim = command([TOOLS/'vsim.exe', '-c', '-lib', 'work', 'tb_cminus_8b6', '-do', 'run -all; quit -f'], d)
    (HERE/'modelsim_8b6.log').write_text(vlog+'\n'+sim, encoding='utf8')
    assert 'TESTE 8B6 PASSOU!' in sim and 'Errors: 0' in sim, sim
    for name in ['assembly_customizado.txt', 'codigo_intermediario.txt', 'codigo_binario.txt', 'programa_64.bin.txt', 'retorno_main.asm', 'ram_8b6.mem', 'hd_8b6.mem']:
        shutil.copyfile(d/name, HERE/name)
    print('PASSOU T8B6-05/06: execucao real e HALT em P0; confira modelsim_8b6.log')
