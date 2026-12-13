"""Recompila os dez fontes aprovados e executa a regressão da ABI no RTL 10E."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
import json
from math import gcd
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

from sondas_10f3 import (BASE2, ETAPA, FPGA, MODELSIM, SO, build, compilar,
                         executar, interpretar, json_gravar, preparar_modelsim)
from recompilar import ENTRADAS_BUILD, NOMES, RAIZ, digest, inventario
sys.path.insert(0, str(BASE2 / "testes"))
from simular_10f2 import ERRO, casos_comparativos, pascal


@dataclass(frozen=True)
class Caso:
    nome: str
    programas: tuple
    entradas: tuple
    esperado: tuple
    grupo: str
    quantum: int
    falhas_pilha: tuple = ()


def casos_10f3():
    for caso in casos_comparativos():
        if caso.versao == "10f2":
            yield Caso(caso.nome.removesuffix("_10f2") + "_10f3",
                       caso.programas, caso.entradas, caso.esperado, caso.grupo, caso.quantum)
    yield Caso("recursao_quantum4", ("fib","gcd"), ([12],[17711,28657]), ([144],[1]),
               "concorrencia_nova", 4)
    yield Caso("dez_pascal", ("pascal",)*10, ([10],)*10, (pascal(10),)*10,
               "concorrencia_nova", 512)
    pares = ([0,0],[17,0],[0,17],[1024,1024],[17711,28657],[32767,32766],
             [24,16],[270,192],[987,610],[32767,16384])
    yield Caso("dez_gcd", ("gcd",)*10, pares, tuple([gcd(*p)] for p in pares),
               "concorrencia_nova", 512)
    yield Caso("guarda_concorrente", ("guarda","somaAte"), ([6],[500]), ([65538],[125250]),
               "concorrencia_nova", 4, (0,))
    yield Caso("guarda_mesmo_id", ("guarda","guarda"), ([6],[5]), ([65538],[82]),
               "concorrencia_nova", 4, (0,))


def recompilar(destino, tmp):
    logs = destino / "evidencias/compilacao"
    for dir_ in (logs, destino / "assembly", destino / "binarios"):
        dir_.mkdir(parents=True, exist_ok=True)
    antigo = json.loads((BASE2 / "evidencias/compilacao/inventario.json").read_text(encoding="utf8"))["programas"]
    exe = build(tmp, logs)
    programas, codigo = {}, {}
    for nome in (*NOMES, "guarda"):
        fonte = BASE2 / "fontes" / f"{nome}.cm" if nome != "guarda" else ETAPA / "testes/sondas/guarda.cm"
        sha = digest(fonte)
        if nome != "guarda" and sha != antigo[nome]["sha256_fonte"]:
            raise RuntimeError(f"O fonte de {nome} diverge da referência 10F.2")
        words = compilar(exe, tmp, logs, nome, fonte, SO)
        asm, bin_ = logs / f"{nome}.asm", logs / f"{nome}.bin.txt"
        texto = asm.read_text(encoding="utf8")
        dados = inventario(words)
        if dados["sp_inicial"] != 255 or dados["halt"] or not dados["syscall4"]:
            raise RuntimeError(f"Binário de {nome} diverge da ABI")
        dados.update(
            fonte=str(fonte.relative_to(RAIZ)), sha256_fonte=sha, opcoes=SO,
            sha256_binario=digest(bin_), sha256_assembly=digest(asm),
            ultimo_estatico=int(re.search(r"# dados estaticos: ultimo=(\d+)", texto)[1]),
            reservas=[dict(tipo=tipo, funcao=funcao, palavras=int(n)) for tipo, funcao, n in
                      re.findall(r"^# reserva (\w+) (\w+) palavras=(\d+)$", texto, re.M)],
            pc_guarda=len(words)-1 if "_so_pilha_sem_espaco:" in texto else None,
            encerramento="SYSCALL 4",
        )
        if nome != "guarda":
            dados["sha256_binario_10f2"] = antigo[nome]["sha256_binario"]
            dados["palavras_10f2"] = antigo[nome]["maquina"]["instrucoes"]
            shutil.copyfile(asm, destino / "assembly" / f"{nome}.asm")
            shutil.copyfile(bin_, destino / "binarios" / f"{nome}Bin.txt")
        programas[nome], codigo[nome] = dados, words
        print(f"{nome}: {len(words)} palavras", flush=True)
    json_gravar(logs / "inventario.json", dict(
        entradas_build={nome: digest(RAIZ / nome) for nome in ENTRADAS_BUILD}, programas=programas))
    return programas, codigo


def preparar_imagens(saida, dados, codigo, precisa_guarda):
    sys.path.insert(0, str(FPGA / "etapa10c"))
    from gerar_hd import Programa, dados_kernel_referencia, empacotar, serializar
    origem, kernel = dados_kernel_referencia(FPGA / "etapa10e/hd_10e.mem")
    imagens = {}
    for grupo in (False, True) if precisa_guarda else (False,):
        nomes = ("guarda", *NOMES[1:]) if grupo else NOMES
        programas = [Programa(i, nome, codigo[nome], dados[nome]["sha256_binario"])
                     for i, nome in enumerate(nomes, 1)]
        imagem, manifesto = empacotar(kernel, origem, programas)
        nome = "hd_guarda.json" if grupo else "hd_10f3.json"
        json_gravar(saida / nome, manifesto)
        conteudo = serializar(imagem)
        (saida / Path(nome).with_suffix(".mem")).write_bytes(conteudo)
        imagens[grupo] = nome, conteudo
    return imagens


def interpretar_10f3(log):
    dados = interpretar(log)
    texto = log.read_text(errors="replace")
    menu = re.search(r"^# MENU PC (\d+) APRESENTADOS (\d+) FORA_FAIXA (\d+)$", texto, re.M)
    if menu:
        dados["menu"] = dict(zip(("pc","apresentados","fora_faixa"), map(int, menu.groups()), strict=True))
    contexto = re.search(r"^# CONTEXTOS (\d+) RETOMADAS (\d+)$", texto, re.M)
    if not contexto:
        raise ValueError("Medidas de contexto ausentes")
    dados["contextos_conferidos"], dados["retomadas_conferidas"] = map(int, contexto.groups())
    dados["guardas"] = re.findall(r"^# (GUARDA .*)$", texto, re.M)
    for i, p in enumerate(dados["processos"]):
        p["palavras_pilha"] = 256-p["piso_pilha"]
        divisao = re.search(rf"^# DIVISOES {i} (\d+)$", texto, re.M)
        if not divisao:
            raise ValueError("Medidas de divisão ausentes")
        p["div_executadas"] = int(divisao[1])
    return dados


def avaliar(caso, d):
    if d["status_modelsim"] != 0 or d["motivo"] != "ENCERROU":
        return False
    if d["pc_fim"] != 32 or d["encerramentos"] != len(caso.programas):
        return False
    if len(d["guardas"]) != len(caso.falhas_pilha):
        return False
    if d.get("menu") != dict(pc=163, apresentados=sum(map(len, caso.esperado)),
                             fora_faixa=sum(x > 99999999 for e in caso.esperado for x in e)):
        return False
    for nome, p, esperado in zip(caso.programas, d["processos"], caso.esperado, strict=True):
        if p["saidas"] != esperado or any(p[k] for k in ("overflow_alu","underflow_alu","overflow_buffer")):
            return False
        if esperado == [ERRO] and nome != "potencia" and (p["chamadas"] or p["vetor"]):
            return False
    if caso.grupo.startswith("concorrencia"):
        if not d["irqs"] or not d["retomadas_conferidas"]:
            return False
        if (d["cargas"] == 1) != (len(set(caso.programas)) == 1):
            return False
    return True


def rodar(caso, tmp, saida, imagens, dados):
    work = tmp / caso.nome
    work.mkdir()
    shutil.copytree(tmp / "work", work / "work")
    manifesto, imagem = imagens["guarda" in caso.programas]
    (work / "hd_10e.mem").write_bytes(imagem)
    entradas, config = [], []
    for i, (programa, ins) in enumerate(zip(caso.programas, caso.entradas, strict=True)):
        entradas.extend(ins + [0]*(12-len(ins)))
        info = dados[programa]
        config.extend([
            1 if programa == "guarda" else NOMES.index(programa)+1, len(ins), info["ultimo_estatico"],
            16 if programa in {"busca","minmax","pascal","sort"} else -1, 38,
            info["pc_guarda"] if i in caso.falhas_pilha else -1, 243 if i in caso.falhas_pilha else -1,
        ])
    (work / "entradas.hex").write_text("".join(f"{x:04x}\n" for x in entradas+[0]*(120-len(entradas))),
                                       encoding="ascii")
    (work / "config.hex").write_text("".join(f"{x & 0xffffffff:08x}\n" for x in config+[0]*(70-len(config))),
                                     encoding="ascii")
    estresse = caso.nome == "somaAte_switch_max_10f3"
    args = dict(n=len(caso.programas), menu=1, sp=255, max_commits=800000 if estresse else 450000,
                max_ciclos=1450000 if estresse else 900000)
    log = saida / f"{caso.nome}.log"
    meta = dict(caso=caso.nome, programas=caso.programas, entradas=caso.entradas,
                esperado=caso.esperado, quantum=caso.quantum, grupo=caso.grupo,
                manifesto=manifesto, limites=args, config=config, passou=False)
    try:
        meta["status_modelsim"] = executar(
            [MODELSIM/"vsim.exe", "-c", "-voptargs=+acc", f"-gQUANTUM={caso.quantum}", "tb_programa10f3",
             *(f"+{k}={v}" for k,v in args.items()), "-do", "run -all; quit -f"], work, log)
        meta.update(interpretar_10f3(log))
        meta["passou"] = avaliar(caso, meta)
    except (ValueError, OSError, subprocess.TimeoutExpired) as erro:
        meta["erro_infraestrutura"] = str(erro)
    print(caso.nome, "PASS" if meta["passou"] else "FALHOU", meta.get("motivo",""), flush=True)
    return meta


def impacto(destino, resultados):
    ref = BASE2 / "evidencias/modelsim/resultados.json"
    antigos = {c["caso"]:c for c in json.loads(ref.read_text(encoding="utf8"))["casos"]
               if c["versao"] == "10f2"}
    comparacao = []
    for novo in resultados:
        nome = novo["caso"].removesuffix("_10f3")
        if nome+"_10f2" not in antigos or not novo["passou"]:
            continue
        velho = antigos[nome+"_10f2"]
        comparacao.append(dict(
            caso=nome, programas=novo["programas"], antes=velho["caso"], depois=novo["caso"],
            instrucoes=[velho["instrucoes_executadas"], novo["instrucoes_executadas"]],
            ciclos=[velho["ciclos"], novo["ciclos"]],
            processos=[{k:[p0[k],p1[k]] for k in ("piso_pilha","palavras_pilha","profundidade","contagem")}
                       for p0,p1 in zip(velho["processos"],novo["processos"],strict=True)]))
    json_gravar(destino / "impacto_10f2_10f3.json", dict(
        sha256_referencia=digest(ref), comparacoes=comparacao))


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--saida", type=Path, default=ETAPA)
    cli.add_argument("--filtro", default=".*")
    cli.add_argument("--jobs", type=int, default=4)
    args = cli.parse_args()
    destino = args.saida.resolve()
    saida = destino / "evidencias/modelsim"
    saida.mkdir(parents=True, exist_ok=True)
    casos = [c for c in casos_10f3() if re.search(args.filtro, c.nome)]
    if not casos:
        cli.error("Nenhum caso selecionado")
    tmp = Path(tempfile.mkdtemp(prefix="FPGA_10F3D_"))
    dados, codigo = recompilar(destino, tmp)
    imagens = preparar_imagens(saida, dados, codigo, any("guarda" in c.programas for c in casos))
    bench = ETAPA / "testes/tb_programa10f3.v"
    preparar_modelsim(tmp, saida, bench)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        resultados = list(pool.map(lambda c: rodar(c,tmp,saida,imagens,dados), casos))
    json_gravar(saida / "resultados.json", dict(
        copia=str(tmp), sha256_bancada=digest(bench), casos=resultados))
    impacto(saida, resultados)
    if not all(c["passou"] for c in resultados):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
