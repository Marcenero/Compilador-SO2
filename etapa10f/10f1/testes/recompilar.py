"""Recompila fontes 10F.1 com o compilador atual e confere cada palavra emitida."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ETAPA = Path(__file__).resolve().parents[1]
RAIZ = ETAPA.parents[1]
NOMES = ("busca", "fat", "fib", "gcd", "minmax", "pascal", "potencia",
         "primos", "somaAte", "sort")
UNIDADES = ("lex.yy.c", "cminus.tab.c", "parser_context.c", "code_generator.c",
            "geradorAssembly.c", "geradorBinario.c")
ENTRADAS_BUILD = (*UNIDADES, "cminusLex.l", "cminusSintSem.y", "cminus.tab.h",
                  "parser_context.h", "code_generator.h", "geradorAssembly.h", "geradorBinario.h")
SONDAS = {
    "retorno_padrao": ("retorno.cm", []),
    "retorno_so": ("retorno.cm", ["--profile", "user", "--so-exit"]),
    "queda_so": ("queda.cm", ["--profile", "user", "--so-exit"]),
    "aninhada": ("aninhada.cm", []),
    "fib_expressao": ("fib_expressao.cm", []),
    "literal_16384": ("literal_16384.cm", []),
    "relacional_valor": ("relacional_valor.cm", []),
    "slot_p0": ("retorno.cm", ["--data-slot", "p0", "--so-exit"]),
    "slot_p1": ("retorno.cm", ["--data-slot", "p1", "--so-exit"]),
    "slot_vetor": ("busca.cm", ["--data-slot", "p0"]),
    "sem_sinal": ("sem_sinal.cm", []),
    "perfil_bios": ("retorno.cm", ["--profile", "bios"]),
    "perfil_kernel": ("retorno.cm", ["--profile", "kernel"]),
}
OPS = ("add sub mult div rem and or xor not slt addi subi multi divi andi ori slti "
       "loadIM load store loadI storeI loadD storeD move beq bne bgt bge blt ble "
       "jump jumpR jal nop halt in out syscall eret").split()
OPCODES = {**dict(zip(OPS, range(len(OPS)), strict=True)),
           "bootend": 42, "bootload": 44, "iniciar_usuario": 45}


def digest(arquivo):
    return sha256(arquivo.read_bytes()).hexdigest()


def palavras(arquivo):
    linhas = arquivo.read_bytes().splitlines()
    if not linhas or any(not re.fullmatch(rb"[01]{32}", linha) for linha in linhas):
        raise ValueError(f"{arquivo}: esperadas linhas binárias de 32 bits")
    return [int(linha, 2) for linha in linhas]


def reg(texto):
    assert re.fullmatch(r"t(?:[0-9]|[1-5][0-9]|6[0-3])", texto), texto
    return int(texto[1:])


def conferir_assembly(arquivo, binario):
    rotulos, instrucoes, divergencias = {}, [], []
    for linha in arquivo.read_text(encoding="utf-8").splitlines():
        instrucao = linha.split("#", 1)[0].strip()
        if instrucao.endswith(":"):
            nome = instrucao[:-1]
            assert nome not in rotulos, nome
            rotulos[nome] = len(instrucoes)
        elif instrucao:
            instrucoes.append(instrucao.split())

    def valor(texto):
        return int(texto) if re.fullmatch(r"-?\d+", texto) else rotulos[texto]

    def campo(numero, bits, pc):
        if not 0 <= numero < 1 << bits:
            divergencias.append(dict(pc=pc, valor_assembly=numero, bits=bits,
                                     valor_codificado=numero & ((1 << bits) - 1)))
        return numero & ((1 << bits) - 1)

    codificadas = []
    for pc, (mnem, *args) in enumerate(instrucoes):
        op = OPCODES[mnem]
        word = op << 26
        if op in (0, 1, 2, 3, 4, 5, 6, 7, 9):
            rd, rs, rt = map(reg, args)
            word |= rd << 20 | rs << 14 | rt << 8
        elif op in (8, 20, 21, 24):
            rd, rs = map(reg, args)
            word |= rd << 20 | rs << 14
        elif op in (17, 18, 19):
            rd, im = args
            word |= reg(rd) << 20 | campo(valor(im), 14 if op == 17 else 20, pc)
        elif 25 <= op <= 30:
            rs, rt, im = args
            destino = valor(im) - pc - 1 if im in rotulos else valor(im)
            word |= reg(rs) << 20 | reg(rt) << 14 | campo(destino, 14, pc)
        elif op in (10, 11, 12, 13, 14, 15, 16, 22, 23):
            rd, rs, im = args
            word |= reg(rd) << 20 | reg(rs) << 14 | campo(valor(im), 14, pc)
        elif op in (31, 33, 38, 44, 45):
            (im,) = args
            word |= campo(valor(im), 26, pc)
        elif op in (32, 36, 37):
            (rd,) = args
            word |= reg(rd) << 20
        else:
            assert op in (34, 35, 39, 42) and not args, (mnem, args)
        codificadas.append(word)
    assert codificadas == binario, f"Assembly e binário incompatíveis em {arquivo}"
    return divergencias


def inventario(words):
    assert 1 <= len(words) <= 1024
    sp = words[0]
    assert sp >> 26 == 17 and (sp >> 20) & 63 == 61 and words[1] >> 26 == 31
    diretos, saltos, chamadas, restos = set(), [], [], []
    for pc, word in enumerate(words):
        op = word >> 26
        assert op <= 38 and (op != 38 or word & 0x3ffffff == 4), (pc, op)
        if op in (18, 19):
            endereco = word & 0xfffff
            assert endereco <= 255, (pc, endereco)
            diretos.add(endereco)
        if 25 <= op <= 31 or op == 33:
            alvo = pc + 1 + (word & 0x3fff) if op <= 30 else word & 0x3ffffff
            assert 0 <= alvo < len(words), (pc, alvo)
            saltos.append(dict(pc=pc, alvo=alvo, opcode=op))
            if op == 33:
                chamadas.append(dict(pc=pc, alvo=alvo))
        if op == 4:
            restos.append(pc)
    return dict(instrucoes=len(words), sp_inicial=sp & 0x3fff,
                diretos=sorted(diretos), saltos=saltos, jal=chamadas, rem=restos,
                syscall4=[pc for pc, word in enumerate(words) if word == (38 << 26) + 4],
                halt=[pc for pc, word in enumerate(words) if word == 35 << 26])


def executar(comando, cwd, log):
    with log.open("wb") as saida:
        saida.write((subprocess.list2cmdline([str(arg) for arg in comando]) + "\n").encode())
        saida.flush()
        return subprocess.run(comando, cwd=cwd, stdout=saida, stderr=subprocess.STDOUT,
                              timeout=120).returncode


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--gcc", default="gcc")
    cli.add_argument("--saida", type=Path, default=ETAPA)
    args = cli.parse_args()
    saida = args.saida.resolve()
    compilacoes = saida / "evidencias/compilacao"
    for pasta in (compilacoes, saida / "assembly", saida / "binarios"):
        pasta.mkdir(parents=True, exist_ok=True)
    resultado = dict(entradas_build={nome: digest(RAIZ / nome) for nome in ENTRADAS_BUILD},
                     programas={}, sondas={})
    with tempfile.TemporaryDirectory(prefix="comp_10f1_") as tmp:
        tmp = Path(tmp)
        exe = tmp / "cminus.exe"
        executar([args.gcc, "--version"], RAIZ, compilacoes / "gcc.log")
        comando = [args.gcc, "-std=gnu11", "-g", "-Wall", "-Wno-unused-function",
                   "-o", exe, *UNIDADES]
        if executar(comando, RAIZ, compilacoes / "build.log"):
            raise RuntimeError("Falha na compilação do compilador, consulte build.log")
        dados = [(n, RAIZ / "algoritmos" / f"{n}.cm", [], True) for n in NOMES]
        dados += [(n, (ETAPA / "testes/sondas" / f).resolve() if n != "slot_vetor"
                   else RAIZ / "algoritmos/busca.cm", opcoes, False)
                  for n, (f, opcoes) in SONDAS.items()]
        for nome, fonte, opcoes, principal in dados:
            pasta = tmp / nome
            pasta.mkdir()
            log = compilacoes / f"{nome}.log"
            erro_execucao = None
            try:
                rc = executar([exe, *opcoes, fonte], pasta, log)
            except (subprocess.TimeoutExpired, OSError) as erro:
                rc = None
                erro_execucao = str(erro)
                with log.open("a", encoding="utf-8") as stream:
                    stream.write(f"\nFalha de execução: {erro_execucao}\n")
            assembly, binario, ir = (pasta / f for f in
                                    ("assembly_customizado.txt", "codigo_binario.txt", "codigo_intermediario.txt"))
            info = dict(fonte=str(fonte.relative_to(RAIZ)), sha256_fonte=digest(fonte),
                        opcoes=opcoes, retorno=rc, compilou=False)
            if erro_execucao:
                info["erro_execucao"] = erro_execucao
            if principal:
                historico = fonte.with_name(f"{nome}Bin.txt")
                palavras_antigas = palavras(historico)
                info.update(sha256_historico=digest(historico), historico=inventario(palavras_antigas))
            tabela = resultado["programas" if principal else "sondas"]
            tabela[nome] = info
            for artefato, sufixo in ((ir, "ir.txt"), (assembly, "asm"), (binario, "bin.txt")):
                if artefato.is_file():
                    shutil.copyfile(artefato, compilacoes / f"{nome}.{sufixo}")
            if rc == 0 and all(f.is_file() for f in (assembly, binario, ir)):
                try:
                    words = palavras(binario)
                    info.update(novo=inventario(words),
                                truncamentos=conferir_assembly(assembly, words),
                                sha256_novo=digest(binario), sha256_assembly=digest(assembly),
                                sha256_ir=digest(ir), compilou=True)
                    if principal:
                        info.update(igual_historico=words == palavras_antigas,
                                    palavras_diferentes_posicional=sum(a != b for a, b in
                                        zip(words, palavras_antigas)) + abs(len(words) - len(palavras_antigas)))
                        shutil.copyfile(assembly, saida / "assembly" / f"{nome}.asm")
                        shutil.copyfile(binario, saida / "binarios" / f"{nome}Bin.txt")
                except (AssertionError, ValueError, KeyError) as erro:
                    info["erro_verificacao"] = str(erro)
            print(nome, "ok" if info["compilou"] else f"sem binário utilizável (retorno {rc})")
    (compilacoes / "inventario.json").write_text(
        json.dumps(resultado, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
