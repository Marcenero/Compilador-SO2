import pathlib
import shutil
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
with tempfile.TemporaryDirectory(dir=HERE) as td:
    d = pathlib.Path(td)
    for pattern in ['*.c', '*.h']:
        for f in ROOT.glob(pattern):
            shutil.copyfile(f, d/f.name)
    (d/'algoritmos').mkdir()
    for f in (ROOT/'algoritmos').glob('*.cm'):
        shutil.copyfile(f, d/'algoritmos'/f.name)
    for directory, files in {
        'etapa8a_auditoria': ['testar_etapa8a.py', 'geradorBinario.original.c', 'bios_referencia.asm'],
        'etapa8b': ['testar_perfis.py', 'testar_origem.py', 'testar_imagens.py', 'testar_modelsim.py', 'criar_imagens.py', 'montar.c', 'cminus_pre_8b.tab.c']
    }.items():
        (d/directory).mkdir()
        for f in files:
            shutil.copyfile(ROOT/directory/f, d/directory/f)
    tests = [
        ('8A', ['etapa8a_auditoria/testar_etapa8a.py']),
        ('8B perfis e dez programas', ['etapa8b/testar_perfis.py']),
        ('8B origem', ['etapa8b/testar_origem.py']),
        ('8B imagens', ['etapa8b/testar_imagens.py']),
        ('6D.3 historico', ['etapa8b/testar_modelsim.py']),
        ('6D.3 imagem reconstruida', ['etapa8b/testar_modelsim.py', '--gerada']),
    ]
    logs = []
    for label, args in tests:
        p = subprocess.run([sys.executable] + args, cwd=d, capture_output=True, text=True, errors='replace', timeout=70)
        logs.append(f'[{label}] exit={p.returncode}\n{p.stdout}\n{p.stderr}')
        (HERE/'regressao_8b6.log').write_text('\n'.join(logs), encoding='utf8')
        if p.returncode:
            raise SystemExit(f'FALHOU {label}; consulte regressao_8b6.log')
        print('PASSOU', label)
