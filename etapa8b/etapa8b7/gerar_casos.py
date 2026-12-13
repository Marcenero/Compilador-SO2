import pathlib
import shutil
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
files = ['lex.yy.c', 'cminus.tab.c', 'parser_context.c', 'code_generator.c', 'geradorAssembly.c', 'geradorBinario.c']
with tempfile.TemporaryDirectory(dir=HERE) as td:
    tmp = pathlib.Path(td)
    compiler, assembler = tmp/'compilador.exe', tmp/'montar.exe'
    for args in [['gcc','-Wall','-Wno-unused-function','-g','-o',compiler]+[ROOT/f for f in files],
                 ['gcc','-Wall','-I',ROOT,HERE.parent/'montar.c',ROOT/'geradorBinario.c','-o',assembler]]:
        p = subprocess.run([str(x) for x in args], cwd=tmp, capture_output=True, text=True, errors='replace')
        assert p.returncode == 0, p.stderr
    for name in ['retorno', 'if_simples', 'if_else', 'laco', 'funcao', 'segundo']:
        p = subprocess.run([str(compiler),'--profile','user',str(HERE/f'{name}.cm')], cwd=tmp, capture_output=True, text=True, errors='replace')
        assert p.returncode == 0, (name,p.stdout,p.stderr)
        shutil.copyfile(tmp/'assembly_customizado.txt', HERE/f'{name}.asm')
        p = subprocess.run([str(assembler),'128' if name == 'segundo' else '64',str(tmp/'assembly_customizado.txt'),str(HERE/f'{name}.bin.txt')], cwd=tmp, capture_output=True, text=True, errors='replace')
        assert p.returncode == 0, (name,p.stderr)
        print(name, len((HERE/f'{name}.bin.txt').read_text().splitlines()), 'instrucoes')
    p = subprocess.run([str(assembler),'64',str(HERE/'syscall.asm'),str(HERE/'syscall.bin.txt')], cwd=tmp, capture_output=True, text=True, errors='replace')
    assert p.returncode == 0, p.stderr
