"""Compara as três versões e valida a apresentação e o retorno ao menu da 10F.2."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ETAPA = Path(__file__).resolve().parents[1]
BASE = ETAPA.parent / "10f1"
sys.path.insert(0, str(BASE / "testes"))
from recompilar import NOMES, RAIZ, digest, executar, inventario, palavras
from simular import CASOS, FPGA, MODELSIM, VETOR, interpretar, json_gravar, pascal

ERRO = 65537
ALTO = [32767, 32766, 32765, 0, 32767, 1, 32764, 32766, 12, 32763]
ORDENADO = list(range(10))
DECRESCENTE = ORDENADO[::-1]
BUSCA_DUP = [9, 0, 2, 0, 1, 8, 4, 7, 5, 3]
AJUSTADOS = {
    ("fat", "zero"): [1],
    ("fat", "treze"): [ERRO],
    ("pascal", "onze"): [ERRO],
    ("potencia", "overflow"): [ERRO],
}
FRONTEIRAS = (
    ("busca", "ultimo", [*VETOR, 0], [9]),
    ("busca", "duplicatas", [*BUSCA_DUP, 0], [1]),
    ("fat", "onze", [11], [39916800]),
    ("fat", "switch_max", [32767], [ERRO]),
    ("fib", "doze", [12], [144]),
    ("fib", "dezesseis", [16], [987]),
    ("fib", "dezessete", [17], [ERRO]),
    ("fib", "switch_max", [32767], [ERRO]),
    ("gcd", "primeiro_zero", [0,17], [17]),
    ("gcd", "iguais", [1024,1024], [1024]),
    ("gcd", "dois_zeros", [0,0], [0]),
    ("gcd", "switch_max", [32767,32766], [1]),
    ("minmax", "repetidos_altos", ALTO, [0,32767]),
    ("minmax", "iguais", [7]*10, [7,7]),
    ("minmax", "zeros", [0]*10, [0,0]),
    ("pascal", "um", [1], pascal(1)),
    ("pascal", "zero", [0], [ERRO]),
    ("pascal", "doze", [12], [ERRO]),
    ("pascal", "switch_max", [32767], [ERRO]),
    ("potencia", "zero_zero", [0,0], [1]),
    ("potencia", "zero_base", [0,32767], [0]),
    ("potencia", "um_base", [1,32767], [1]),
    ("potencia", "base_max", [32767,1], [32767]),
    ("potencia", "quadrado_max", [32767,2], [1073676289]),
    ("potencia", "dois_elevado_31", [2,31], [2147483648]),
    ("potencia", "dois_elevado_32", [2,32], [ERRO]),
    ("potencia", "quase_limite", [1625,3], [1625**3]),
    ("potencia", "cubo_excede", [1626,3], [ERRO]),
    ("potencia", "expoente_max", [2,32767], [ERRO]),
    ("primos", "zero", [0], [0]),
    ("primos", "um", [1], [0]),
    ("primos", "vinte_cinco", [25], [9]),
    ("primos", "cento_vinte_oito", [128], [31]),
    ("primos", "cento_vinte_nove", [129], [ERRO]),
    ("primos", "switch_max", [32767], [ERRO]),
    ("somaAte", "zero", [0], [0]),
    ("somaAte", "um", [1], [1]),
    ("somaAte", "switch_max", [32767], [536854528]),
    ("sort", "crescente", ORDENADO, ORDENADO),
    ("sort", "decrescente", DECRESCENTE, ORDENADO),
    ("sort", "iguais", [9]*10, [9]*10),
    ("sort", "switch_max", ALTO, sorted(ALTO)),
)


@dataclass(frozen=True)
class Caso:
    nome: str
    versao: str
    programas: tuple
    entradas: tuple
    esperado: tuple
    grupo: str
    quantum: int = 512


def casos_comparativos():
    for versao in ("historico", "10f1", "10f2"):
        for nome, tag, dados, esperado in CASOS:
            valores = AJUSTADOS.get((nome, tag), esperado) if versao == "10f2" else esperado
            yield Caso(f"{nome}_{tag}_{versao}", versao, (nome,), (dados,), (valores,), "regressao")
    for nome, tag, dados, esperado in FRONTEIRAS:
        yield Caso(f"{nome}_{tag}_10f2", "10f2", (nome,), (dados,), (esperado,), "fronteira")
    yield Caso("concorrente_distintos_10f2", "10f2", ("fib","gcd"), ([10],[48,18]), ([55],[6]), "concorrencia")
    yield Caso("concorrente_mesmo_id_10f2", "10f2", ("somaAte","somaAte"), ([500],[10]),
               ([125250],[55]), "concorrencia", 4)
    yield Caso("concorrente_invalido_10f2", "10f2", ("fib","fat"), ([10],[13]), ([55],[ERRO]), "concorrencia", 4)


def binario(etapa, versao, nome):
    pastas = {"historico": RAIZ / "algoritmos", "10f1": BASE / "binarios", "10f2": etapa / "binarios"}
    return pastas[versao] / f"{nome}Bin.txt"


def avaliar(caso, medido, referencias):
    if caso.versao != "10f2":
        sufixo = "historico" if caso.versao == "historico" else "novo"
        ref = referencias[caso.nome.rsplit("_", 1)[0] + "_" + sufixo]
        chaves = ("motivo", "pc_fim", "instrucoes_executadas", "ciclos", "irqs", "cargas", "encerramentos")
        return (all(medido[k] == ref[k] for k in chaves) and
                [{k: p[k] for k in ref["processos"][i]} for i, p in enumerate(medido["processos"])]
                == ref["processos"])
    if medido["motivo"] != "ENCERROU" or "menu" not in medido:
        return False
    for nome, p, esperado in zip(caso.programas, medido["processos"], caso.esperado, strict=True):
        if p["saidas"] != esperado or any(p[k] for k in ("overflow_buffer", "overflow_alu", "underflow_alu")):
            return False
        if esperado == [ERRO] and nome != "potencia" and (p["chamadas"] or p["vetor"]):
            return False
    if caso.grupo == "concorrencia" and (medido["irqs"] == 0 or
            (medido["cargas"] == 1) != (len(set(caso.programas)) == 1)):
        return False
    return (medido["menu"]["apresentados"] == sum(len(e) for e in caso.esperado) and
            medido["menu"]["fora_faixa"] == sum(x > 99999999 for e in caso.esperado for x in e))


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--fpga", type=Path, default=FPGA)
    cli.add_argument("--modelsim", type=Path, default=MODELSIM)
    cli.add_argument("--artefatos", type=Path, default=ETAPA)
    cli.add_argument("--saida", type=Path, default=ETAPA / "evidencias/modelsim")
    cli.add_argument("--filtro", default=".*")
    cli.add_argument("--jobs", type=int, default=3)
    args = cli.parse_args()
    casos = [caso for caso in casos_comparativos() if re.search(args.filtro, caso.nome)]
    if not casos:
        cli.error("Nenhum caso selecionado")
    fpga, modelos, saida = (caminho.resolve() for caminho in (args.fpga, args.modelsim, args.saida))
    saida.mkdir(parents=True, exist_ok=True)
    sys.path.insert(0, str(fpga / "etapa10c"))
    from gerar_hd import Programa, dados_kernel_referencia, empacotar, serializar

    nominal = fpga / "etapa10e/hd_10e.mem"
    origem, kernel = dados_kernel_referencia(nominal)
    arquivo_ref = BASE / "evidencias/modelsim_programas/resultados.json"
    referencias = {c["caso"]: c for c in json.loads(arquivo_ref.read_text(encoding="utf8"))["casos"]}
    tmp = Path(tempfile.mkdtemp(prefix="FPGA_10F2_"))
    subprocess.run([sys.executable, "-B", fpga / "etapa10e/validar_10e.py", "preparar", tmp / "fontes"],
                   check=True)
    base = tmp / "fontes/etapa10e"
    fontes = [(base / f).resolve() for f in re.findall(
        r"^set_global_assignment -name VERILOG_FILE (.+)$", (base / "etapa10e.qsf").read_text(), re.M)]
    bench = tmp / "tb_programa10f2.v"
    shutil.copyfile(Path(__file__).with_name(bench.name), bench)
    for ferramenta, opcoes in (("vlib", ["work"]), ("vlog", ["-sv", "+define+SIMULATION", *fontes, bench])):
        if executar([modelos / f"{ferramenta}.exe", *opcoes], tmp, saida / f"{ferramenta}.log"):
            raise SystemExit(f"{ferramenta} falhou; consulte {saida}")
    print(f"Cópia de ensaio em {tmp}", flush=True)

    imagens = {}
    for versao in dict.fromkeys(caso.versao for caso in casos):
        programas, infos = [], {}
        for nome in NOMES:
            caminho = binario(args.artefatos, versao, nome)
            words = palavras(caminho)
            programas.append(Programa(NOMES.index(nome) + 1, nome, words, digest(caminho)))
            infos[nome] = inventario(words)
        imagem, manifesto = empacotar(kernel, origem, programas)
        arquivo = f"hd_{versao}.json"
        json_gravar(saida / arquivo, manifesto)
        imagens[versao] = serializar(imagem), infos, arquivo

    def testar(caso):
        work = tmp / caso.nome
        work.mkdir()
        log = saida / f"{caso.nome}.log"
        imagem, infos, manifesto = imagens[caso.versao]
        shutil.copytree(tmp / "work", work / "work")
        (work / "hd_10e.mem").write_bytes(imagem)
        padded = [v for ent in (*caso.entradas, *([[]] * (2 - len(caso.entradas))))
                  for v in ent + [0] * (12 - len(ent))]
        (work / "entradas.hex").write_text("".join(f"{v:04x}\n" for v in padded), encoding="ascii")
        args_sim = dict(n=len(caso.programas), menu=int(caso.versao == "10f2"), sp=155)
        for p in range(2):
            nome, ent = (caso.programas[p], caso.entradas[p]) if p < len(caso.programas) else (None, [])
            args_sim[f"id{p}"] = NOMES.index(nome) + 1 if nome else 0
            args_sim[f"n{p}"] = len(ent)
            args_sim[f"estatico{p}"] = max(infos[nome]["diretos"], default=-1) if nome else -1
            args_sim[f"vetor{p}"] = 16 if nome in {"busca", "minmax", "pascal", "sort"} else -1
        estresse = caso.nome == "somaAte_switch_max_10f2"
        args_sim.update(max_commits=800000 if estresse else
                        12000 if caso.versao == "historico" and caso.programas == ("primos",) else 150000,
                        max_ciclos=1450000 if estresse else 480000)
        dados = dict(caso=caso.nome, versao=caso.versao, programas=caso.programas, entradas=caso.entradas,
                     esperado=caso.esperado, grupo=caso.grupo, quantum=caso.quantum, manifesto=manifesto,
                     limites=args_sim, passou=False)
        try:
            comando = [modelos / "vsim.exe", "-c", "-voptargs=+acc", f"-gQUANTUM={caso.quantum}",
                       "tb_programa10f2", *(f"+{k}={v}" for k, v in args_sim.items()),
                       "-do", "run -all; quit -f"]
            dados["status_modelsim"] = executar(comando, work, log)
            dados.update(interpretar(log))
            if dados["status_modelsim"] or len(dados["processos"]) != len(caso.programas):
                raise ValueError("ModelSim retornou erro ou PID faltando")
            txt = log.read_text(errors="replace")
            for i, proc in enumerate(dados["processos"]):
                divisoes = re.search(rf"^# DIVISOES {i} (\d+)$", txt, re.M)
                if not divisoes:
                    raise ValueError(f"Medida de divisões ausente para P{i}")
                proc["div_executadas"] = int(divisoes[1])
                proc["palavras_pilha"] = 0 if proc["piso_pilha"] == 256 else 156 - proc["piso_pilha"]
            menu = re.search(r"^# MENU PC (\d+) APRESENTADOS (\d+) FORA_FAIXA (\d+)$", txt, re.M)
            if menu:
                dados["menu"] = dict(zip(("pc", "apresentados", "fora_faixa"), map(int, menu.groups()), strict=True))
            dados["passou"] = avaliar(caso, dados, referencias)
        except (ValueError, subprocess.TimeoutExpired, OSError) as erro:
            dados["erro_infraestrutura"] = str(erro)
        print(caso.nome, "PASS" if dados["passou"] else "FALHOU", dados.get("motivo", ""), flush=True)
        return dados

    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        resultados = list(pool.map(testar, casos))
    json_gravar(saida / "resultados.json", dict(sha256_hd_nominal=digest(nominal),
        sha256_referencia_10f1=digest(arquivo_ref), sha256_bancada=digest(bench),
        copia_temporaria=str(tmp), casos=resultados))
    if not all(c["passou"] for c in resultados):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
