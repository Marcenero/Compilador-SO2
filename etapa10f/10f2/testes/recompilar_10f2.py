"""Recompila os fontes de trabalho da 10F.2 com o toolchain da 10F.1."""

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ETAPA = Path(__file__).resolve().parents[1]
BASE = ETAPA.parent / "10f1"
sys.path.insert(0, str(BASE / "testes"))
from recompilar import (RAIZ, NOMES, UNIDADES, ENTRADAS_BUILD, conferir_assembly,
                        digest, executar, inventario, palavras)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--gcc", default="gcc")
    parser.add_argument("--saida", type=Path, default=ETAPA)
    args = parser.parse_args()
    saida = args.saida.resolve()
    logs = saida / "evidencias/compilacao"
    for pasta in (logs, saida / "assembly", saida / "binarios"):
        pasta.mkdir(parents=True, exist_ok=True)

    referencia = json.loads((BASE / "evidencias/compilacao/inventario.json").read_text(encoding="utf8"))
    build = {nome: digest(RAIZ / nome) for nome in ENTRADAS_BUILD}
    if build != referencia["entradas_build"]:
        raise SystemExit("Os arquivos do compilador divergem da referência 10F.1")

    programas = {}
    with tempfile.TemporaryDirectory(prefix="comp_10f2_") as tmp:
        tmp = Path(tmp)
        exe = tmp / "cminus.exe"
        executar([args.gcc, "--version"], RAIZ, logs / "gcc.log")
        comando = [args.gcc, "-std=gnu11", "-g", "-Wall", "-Wno-unused-function", "-o", exe, *UNIDADES]
        if executar(comando, RAIZ, logs / "build.log"):
            raise SystemExit("Falha no build. Consulte build.log")
        for nome in NOMES:
            fonte = ETAPA / "fontes" / f"{nome}.cm"
            antigo = referencia["programas"][nome]
            inicial = BASE / "binarios" / f"{nome}Bin.txt"
            work = tmp / nome
            work.mkdir()
            info = dict(fonte=str(fonte.relative_to(RAIZ)), sha256_fonte=digest(fonte),
                        sha256_fonte_10f1=antigo["sha256_fonte"],
                        sha256_binario_historico=antigo["sha256_historico"],
                        sha256_binario_10f1=digest(inicial), opcoes=[], perfil="user",
                        compilou=False)
            programas[nome] = info
            try:
                if info["sha256_binario_10f1"] != antigo["sha256_novo"]:
                    raise ValueError("Binário de referência diverge do inventário 10F.1")
                info["retorno"] = executar([exe, fonte], work, logs / f"{nome}.log")
                if info["retorno"] != 0:
                    raise ValueError("Compilador retornou erro")
                asm = work / "assembly_customizado.txt"
                binario = work / "codigo_binario.txt"
                ir = work / "codigo_intermediario.txt"
                words = palavras(binario)
                info["maquina"] = inventario(words)
                info["truncamentos"] = conferir_assembly(asm, words)
                if info["truncamentos"] or info["maquina"]["sp_inicial"] != 155:
                    raise ValueError("Imediato truncado ou SP divergente")
                info.update(sha256_binario=digest(binario), sha256_assembly=digest(asm),
                            sha256_intermediario=digest(ir), igual_10f1=words == palavras(inicial))
                shutil.copyfile(asm, saida / "assembly" / f"{nome}.asm")
                shutil.copyfile(binario, saida / "binarios" / f"{nome}Bin.txt")
                shutil.copyfile(ir, logs / f"{nome}.ir.txt")
                info["compilou"] = True
                print(f"{nome}: {len(words)} palavras, SP 155", flush=True)
            except (OSError, subprocess.TimeoutExpired, ValueError, AssertionError, KeyError) as erro:
                info["erro"] = str(erro)
                print(f"{nome}: falha ({erro})", flush=True)
    (logs / "inventario.json").write_text(
        json.dumps(dict(entradas_build=build, programas=programas), indent=2, ensure_ascii=False) + "\n",
        encoding="utf8")
    if not all(item["compilou"] for item in programas.values()):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
