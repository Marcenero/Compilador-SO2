import json
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
HERE = pathlib.Path(__file__).resolve().parent
RTL = pathlib.Path(r'C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA\BIOSVerilog\BiosROM.v')

def run(args, cwd):
    return subprocess.run([str(x) for x in args], cwd=cwd, capture_output=True, text=True)

with tempfile.TemporaryDirectory(dir=HERE) as td:
    tmp = pathlib.Path(td)
    harness = tmp / 'montador.c'
    harness.write_text('#include "geradorBinario.h"\nint main(int n,char **v){if(n!=3)return 2;gerarBinario(v[1],v[2]);return 0;}\n')
    exe = tmp / 'montador.exe'
    cmd = ['gcc', '-Wall', '-I', str(ROOT), str(harness), str(ROOT/'geradorBinario.c'), '-o', str(exe)]
    p = run(cmd, tmp)
    assert p.returncode == 0, p.stderr
    current = tmp/'cminus.exe'
    files = ['lex.yy.c', 'cminus.tab.c', 'parser_context.c', 'code_generator.c', 'geradorAssembly.c', 'geradorBinario.c']
    p = run(['gcc', '-Wall', '-Wno-unused-function', '-g', '-o', current] + [ROOT/f for f in files], tmp)
    assert p.returncode == 0, p.stderr
    baseline = tmp/'cminus_base.exe'
    base_files = [ROOT/f for f in files[:-1]] + [HERE/'geradorBinario.original.c']
    p = run(['gcc', '-Wall', '-Wno-unused-function', '-g', '-I', ROOT, '-o', baseline] + base_files, tmp)
    assert p.returncode == 0, p.stderr
    regressions = {}
    for source in sorted((ROOT/'algoritmos').glob('*.cm')):
        outputs = []
        for compiler in [baseline, current]:
            out = tmp/'codigo_binario.txt'
            out.unlink(missing_ok=True)
            p = run([compiler, source], tmp)
            outputs.append((p.returncode, out.read_bytes() if out.exists() else None, p.stderr))
        regressions[source.name] = {'base': outputs[0][0], 'atual': outputs[1][0], 'binarios_iguais': outputs[0][1] == outputs[1][1] and outputs[0][1] is not None, 'erro_base': outputs[0][2]}
        assert outputs[0][:2] == outputs[1][:2], source.name

    def assemble(src):
        asm, out = tmp/'teste.asm', tmp/'bin.txt'
        asm.write_text(src, encoding='ascii')
        out.unlink(missing_ok=True)
        p = run([exe, asm, out], tmp)
        return p, out.read_text().splitlines() if out.exists() else []

    checks = 0
    for name, opcode in [('syscall',38), ('bootload',44), ('iniciar_usuario',45)]:
        for value in [0, 4, 67108863]:
            p, words = assemble(f'{name} {value}\n')
            assert p.returncode == 0 and words == [format((opcode << 26) | value, '032b')], (name, value, p.stderr)
            checks += 1
        for operand in ['', '-1', '67108864', '9999999999999999999999999', '4x', '4 5', '0 1 2 3 4 5 6 7 8']:
            p, _ = assemble(f'{name} {operand}\n')
            assert p.returncode != 0, (name, operand)
            checks += 1
    for name, opcode in [('eret',39), ('bootend',42)]:
        p, words = assemble(name+'\n')
        assert p.returncode == 0 and words == [format(opcode << 26, '032b')]
        p, _ = assemble(name+' 0\n')
        assert p.returncode != 0
        checks += 2
    p, _ = assemble('desconhecida 0\n')
    assert p.returncode != 0
    checks += 1
    p, words = assemble((HERE/'bios_referencia.asm').read_text(encoding='utf-8-sig'))
    assert p.returncode == 0
    rom = RTL.read_text()
    for fragment in ['{6\'d34, 26\'d0}', '{6\'d17, 6\'d5, 20\'d7}', '{6\'d44, ID_BOOT}', '{6\'d17, 6\'d5, 20\'d0}', '{6\'d42, 26\'d0}']:
        assert fragment in rom, fragment
    expected = [34<<26, (17<<26)|(5<<20)|7, 44<<26, (17<<26)|(5<<20), 42<<26]
    assert words == [format(w, '032b') for w in expected]
    (HERE/'bios_referencia.bin.txt').write_text('\n'.join(words)+'\n', encoding='ascii')
    (HERE/'resultados_testes.json').write_text(json.dumps({'regressoes': regressions, 'casos_instrucoes_e_invalidos': checks, 'bios': words}, indent=2, ensure_ascii=False), encoding='utf8')
    print(json.dumps({'regressoes': regressions, 'casos_instrucoes_e_invalidos': checks, 'bios': words}, indent=2, ensure_ascii=False))
