import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
HERE = ROOT / 'etapa8b'
SOURCES = ['lex.yy.c', 'parser_context.c', 'code_generator.c', 'geradorAssembly.c', 'geradorBinario.c']

def call(args, cwd, **kwargs):
    return subprocess.run([str(x) for x in args], cwd=cwd, capture_output=True, **kwargs)

with tempfile.TemporaryDirectory(dir=HERE) as t:
    d = pathlib.Path(t)
    builds = []
    for parser, name in [(HERE/'cminus_pre_8b.tab.c', 'baseline.exe'), (ROOT/'cminus.tab.c', 'atual.exe')]:
        exe = d/name
        p = call(['gcc', '-Wall', '-Wno-unused-function', '-g', '-I', ROOT, '-o', exe, parser] + [ROOT/x for x in SOURCES], d)
        assert p.returncode == 0, p.stderr
        builds.append(exe)
    baseline, current = builds
    for src in sorted((ROOT/'algoritmos').glob('*.cm')):
        outputs = []
        for args in [[baseline, src], [current, src], [current, '--profile', 'user', src], [current, src, '--profile', 'user']]:
            for f in ['codigo_binario.txt', 'assembly_customizado.txt', 'codigo_intermediario.txt']:
                (d/f).unlink(missing_ok=True)
            p = call(args, d)
            assert p.returncode == 0, (src, args, p.stderr)
            outputs.append(tuple((d/f).read_bytes() for f in ['codigo_binario.txt', 'assembly_customizado.txt', 'codigo_intermediario.txt']))
        assert all(x == outputs[0] for x in outputs), src
        print('PASSOU', src.name, 'baseline = padrao = user explicito')
    sentinel = d/'codigo_binario.txt'
    for args, expected in [(['--profile','bios'], b'nao implementada'), (['--profile','kernel'], b'nao implementada'), (['--profile','invalid'], b'perfil invalido'), (['--profile'], b'unico'), (['--profile','user','--profile','user'], b'unico'), (['--unknown'], b'inesperado')]:
        sentinel.write_bytes(b'nao sobrescrever')
        p = call([current]+args, d)
        assert p.returncode != 0 and expected in p.stderr and sentinel.read_bytes() == b'nao sobrescrever', (args, p.stderr)
        print('PASSOU rejeicao', ' '.join(args))
    data = (ROOT/'algoritmos'/'gcd.cm').read_bytes()
    for args in [[], ['--profile','user']]:
        p = call([current]+args, d, input=data)
        assert p.returncode == 0, p.stderr
    print('PASSOU entrada padrao')
