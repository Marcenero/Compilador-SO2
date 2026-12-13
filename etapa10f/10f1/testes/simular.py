"""Executa os binários históricos e novos no shell e RTL da 10E, em TEMP."""

import argparse
import os
from concurrent.futures import ThreadPoolExecutor
import json
from math import comb
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

from recompilar import ETAPA, RAIZ, NOMES, digest, executar, inventario, palavras

FPGA = Path(os.environ.get("C_MINUS_FPGA_HISTORICO", RAIZ.parent / "Unifesp/Lab. CD/FPGA"))
MODELSIM = Path("C:/intelFPGA_lite/19.1/modelsim_ase/win32aloem")
VETOR = [9, 3, 7, 1, 8, 2, 6, 5, 4, 0]
DUPLICATAS = [7, 2, 7, 4, 2, 8, 4, 0, 8, 2]


def pascal(n):
    return [comb(i, j) for i in range(n) for j in range(i + 1)]


CASOS = (
    ("busca", "primeiro", [*VETOR, 9], [0]),
    ("busca", "outro", [*VETOR, 8], [4]),
    ("busca", "ausente", [*VETOR, 11], [11]),
    ("fat", "zero", [0], [1]),
    ("fat", "um", [1], [1]),
    ("fat", "cinco", [5], [120]),
    ("fat", "doze", [12], [479001600]),
    ("fat", "treze", [13], [6227020800]),
    ("fib", "zero", [0], [0]),
    ("fib", "um", [1], [1]),
    ("fib", "seis", [6], [8]),
    ("fib", "dez", [10], [55]),
    ("gcd", "nominal", [48, 18], [6]),
    ("gcd", "zero", [17, 0], [17]),
    ("gcd", "fibonacci", [17711, 28657], [1]),
    ("minmax", "misto", VETOR, [0, 9]),
    ("pascal", "cinco", [5], pascal(5)),
    ("pascal", "dez", [10], pascal(10)),
    ("pascal", "onze", [11], None),
    ("potencia", "nominal", [2, 5], [32]),
    ("potencia", "zero", [2, 0], [1]),
    ("potencia", "overflow", [32767, 3], [32767 ** 3]),
    ("primos", "dois", [2], [1]),
    ("primos", "dez", [10], [4]),
    ("primos", "noventa_sete", [97], [25]),
    ("somaAte", "dez", [10], [55]),
    ("somaAte", "quinhentos", [500], [125250]),
    ("sort", "misto", VETOR, sorted(VETOR)),
    ("sort", "duplicatas", DUPLICATAS, sorted(DUPLICATAS)),
)
SONDAS = (
    ("retorno_padrao", [], [21]), ("retorno_so", [], [21]), ("queda_so", [], [22]),
    ("aninhada", [], [50]), ("fib_expressao", [6], [8]), ("literal_16384", [], [16384]),
    ("relacional_valor", [], [1]), ("slot_p0", [], [21]), ("slot_p1", [], [21]),
    ("sem_sinal", [], [2147483647, 1, 1]),
)
PID_RE = (r"^# PID (\d+) IN (\d+) DEPTH (\d+) CALLS (\d+) SP_LOW (\d+) OVER (\d+) "
          r"UNDER (\d+) REM (\d+) COUNT (\d+) OUT_OVER (\d+)$")
FIM_RE = (r"^# FIM (\w+) PC (\d+) COMMITS (\d+) CICLOS (\d+) IRQ (\d+) "
          r"CARGAS (\d+) HALTS (\d+)$")


def json_gravar(arquivo, valor):
    arquivo.write_text(json.dumps(valor, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def interpretar(log):
    txt = log.read_text(errors="replace")
    fim = re.search(FIM_RE, txt, re.M)
    if not fim or not re.search(r"^# Errors: 0, Warnings: 0", txt, re.M):
        raise ValueError(f"Execução incompleta ou erro do ModelSim. Consulte {log}")
    processos = []
    for pid, *numeros in re.findall(PID_RE, txt, re.M):
        chaves = ("inputs", "profundidade", "chamadas", "piso_pilha", "overflow_alu",
                  "underflow_alu", "rem_executados", "contagem", "overflow_buffer")
        item = dict(zip(chaves, map(int, numeros), strict=True))
        saidas = re.findall(rf"^# BUFFER {pid} (\d+) ([\da-fA-F]{{8}})$", txt, re.M)
        if [int(i) for i, _ in saidas] != list(range(item["contagem"])):
            raise ValueError(f"Buffer incompleto em {log}")
        item["saidas"] = [int(v, 16) for _, v in saidas]
        acessos = re.search(rf"^# DADOS {pid} ([\da-fA-F]+) ([\da-fA-F]+) ([\da-fA-F]+)$", txt, re.M)
        for chave, mascara in zip(("dados_diretos", "vetor", "pilha"), acessos.groups(), strict=True):
            bits = int(mascara, 16)
            item[chave] = [i for i in range(256) if bits & (1 << i)]
        processos.append(item)
    chaves = ("pc_fim", "instrucoes_executadas", "ciclos", "irqs", "cargas", "encerramentos")
    eventos = re.findall(r"^# ((?:LIMITE|ALU_OVER|ALU_UNDER|JUMPR_MAIN|ENCERROU|JAL) .*)$", txt, re.M)
    return dict(motivo=fim[1], processos=processos, eventos=eventos,
                **dict(zip(chaves, map(int, fim.groups()[1:]), strict=True)))


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--fpga", type=Path, default=FPGA)
    cli.add_argument("--modelsim", type=Path, default=MODELSIM)
    cli.add_argument("--artefatos", type=Path, default=ETAPA)
    cli.add_argument("--saida", type=Path, default=ETAPA / "evidencias/modelsim_programas")
    cli.add_argument("--filtro", default=".*", help="Regex sobre a chave do caso")
    cli.add_argument("--jobs", type=int, default=3)
    args = cli.parse_args()
    fpga = args.fpga.resolve()
    modelos = args.modelsim.resolve()
    saida = args.saida.resolve()
    saida.mkdir(parents=True, exist_ok=True)
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(fpga / "etapa10c"))
    from gerar_hd import Programa, dados_kernel_referencia, empacotar, serializar

    nominal = fpga / "etapa10e/hd_10e.mem"
    origem, kernel = dados_kernel_referencia(nominal)
    sondas = args.artefatos / "evidencias/compilacao"
    casos = []
    for variante in ("historico", "novo"):
        for nome, tag, valores, esperado in CASOS:
            casos.append((f"{nome}_{tag}_{variante}", variante, nome, [valores], [esperado], 512))
    for nome, valores, esperado in SONDAS:
        casos.append((nome, "sonda", nome, [valores], [esperado], 512))
    casos.append(("somaAte_dois_pids_novo", "novo", "somaAte", [[500], [10]], [[125250], [55]], 4))
    casos = [caso for caso in casos if re.search(args.filtro, caso[0])]
    if not casos:
        cli.error("O filtro não selecionou casos")

    tmp = Path(tempfile.mkdtemp(prefix="FPGA_10F1_PROGRAMAS_"))
    fontes_temp = tmp / "fontes"
    subprocess.run([sys.executable, "-B", fpga / "etapa10e/validar_10e.py",
                    "preparar", fontes_temp], check=True)
    base = fontes_temp / "etapa10e"
    qsf = (base / "etapa10e.qsf").read_text()
    fontes = [(base / f).resolve() for f in
              re.findall(r"^set_global_assignment -name VERILOG_FILE (.+)$", qsf, re.M)]
    bench = tmp / "tb_programa10f1.v"
    shutil.copyfile(Path(__file__).with_name(bench.name), bench)
    for ferramenta, opcoes in (("vlib", ["work"]), ("vlog", ["-sv", "+define+SIMULATION", *fontes, bench])):
        if executar([modelos / f"{ferramenta}.exe", *opcoes], tmp, saida / f"{ferramenta}.log"):
            raise RuntimeError(f"{ferramenta} falhou. Consulte {saida}")
    print(f"Cópia de ensaio em {tmp}", flush=True)

    imagens = {}
    for _, variante, nome, *_ in casos:
        chave = variante, nome
        if chave in imagens:
            continue
        if variante == "sonda":
            caminho = sondas / f"{nome}.bin.txt"
        elif variante == "novo":
            caminho = args.artefatos / "binarios" / f"{nome}Bin.txt"
        else:
            caminho = RAIZ / "algoritmos" / f"{nome}Bin.txt"
        words = palavras(caminho)
        id_programa = 1 if variante == "sonda" else NOMES.index(nome) + 1
        imagem, manifesto = empacotar(kernel, origem, [Programa(id_programa, nome, words, digest(caminho))])
        manifesto_path = saida / f"hd_{variante}_{nome}.json"
        json_gravar(manifesto_path, manifesto)
        imagens[chave] = id_programa, serializar(imagem), inventario(words), manifesto_path.name

    def testar(caso):
        chave, variante, nome, entradas, esperado, quantum = caso
        work = tmp / chave
        work.mkdir()
        log = saida / f"{chave}.log"
        id_programa, imagem, info, manifesto = imagens[variante, nome]
        shutil.copytree(tmp / "work", work / "work")
        (work / "hd_10e.mem").write_bytes(imagem)
        padded = [v for ent in (entradas + [[]] * (2 - len(entradas)))
                  for v in ent + [0] * (12 - len(ent))]
        (work / "entradas.hex").write_text("".join(f"{v:04x}\n" for v in padded), encoding="ascii")
        dados = dict(caso=chave, programa=nome, variante=variante, entradas=entradas,
                     esperado=esperado, quantum=quantum, manifesto=manifesto)
        args_verilog = dict(id=id_programa, n=len(entradas), n0=len(entradas[0]),
                            n1=len(entradas[1]) if len(entradas) == 2 else 0,
                            estatico=max(info["diretos"], default=-1),
                            vetor=16 if nome in {"busca", "minmax", "pascal", "sort"} else -1,
                            tamanho_vetor=10, sp=info["sp_inicial"],
                            max_commits=12000 if nome == "primos" and variante == "historico" else 150000,
                            max_ciclos=480000)
        dados["limites"] = args_verilog
        try:
            comando = [modelos / "vsim.exe", "-c", "-voptargs=+acc", f"-gQUANTUM={quantum}",
                       "tb_programa10f1", *(f"+{k}={v}" for k, v in args_verilog.items()),
                       "-do", "run -all; quit -f"]
            rc = executar(comando, work, log)
            dados["status_modelsim"] = rc
            dados.update(interpretar(log))
            if len(dados["processos"]) != len(entradas) or rc != 0:
                raise ValueError(f"Contagem de PIDs ou retorno incorreto. Consulte {log}")
            buffers = [p["saidas"] for p in dados["processos"]]
            dados["confere"] = (dados["motivo"] == "ENCERROU" and buffers == esperado and
                               all(not p["overflow_buffer"] for p in dados["processos"]))
            resumo = f"{dados['motivo']} {'OK' if dados['confere'] else 'DIVERGIU'}"
        except (ValueError, subprocess.TimeoutExpired, OSError) as erro:
            dados["erro_infraestrutura"] = str(erro)
            resumo = f"ERRO {erro}"
        print(chave, resumo, flush=True)
        return dados

    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        resultados = list(pool.map(testar, casos))
    json_gravar(saida / "resultados.json", dict(sha256_hd_nominal=digest(nominal),
               sha256_bancada=digest(bench), copia_temporaria=str(tmp), casos=resultados))
    if any("erro_infraestrutura" in caso for caso in resultados):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
