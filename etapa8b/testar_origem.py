import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
HERE = ROOT/'etapa8b'
with tempfile.TemporaryDirectory(dir=HERE) as t:
    d = pathlib.Path(t)
    exe = d/'montar.exe'
    p = subprocess.run(['gcc', '-Wall', '-I', str(ROOT), str(HERE/'montar.c'), str(ROOT/'geradorBinario.c'), '-o', str(exe)], capture_output=True)
    assert p.returncode == 0, p.stderr
    asm, out = d/'entrada.asm', d/'saida.txt'
    def run(origin, source):
        asm.write_text(source, encoding='ascii')
        out.unlink(missing_ok=True)
        p = subprocess.run([str(exe), str(origin), str(asm), str(out)], capture_output=True)
        return p, [int(x, 2) for x in out.read_text().splitlines()] if out.exists() else []
    src = 'inicio: nop\njump fim\nbeq t1 t2 fim\nnop\nfim: halt\n'
    for origin in (0, 64, 128):
        p, words = run(origin, src)
        assert p.returncode == 0, p.stderr
        assert words == [34<<26, (31<<26)|(origin+4), (25<<26)|(1<<20)|(2<<14)|1, 34<<26, 35<<26], words
    p, words = run(2047, 'nop\n')
    assert p.returncode == 0 and words == [34<<26]
    for origin, src in [(2047, 'nop\nnop\n'), (2048, 'nop\n'), (-1, 'nop\n'), (0, 'inicio: nop\nbeq t1 t2 inicio\n'), (0, 'beq t1 t2 inexistente\n')]:
        p, _ = run(origin, src)
        assert p.returncode != 0, (origin, src)
    print('PASSOU origens 0/64/128, jump absoluto, branch positivo, limites e rejeicao de branch negativo')
