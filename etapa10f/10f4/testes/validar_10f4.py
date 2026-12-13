"""Gera o kernel e executa a regressão integrada no RTL 10E sob TEMP."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ETAPA = Path(__file__).resolve().parents[1]
BASE3 = ETAPA.parent / "10f3"
sys.path.insert(0, str(BASE3 / "testes"))
from sondas_10f3 import (FPGA, MODELSIM, RAIZ, SO, build, digest, executar, json_gravar,
                         palavras, preparar_modelsim)
from validar_10f3 import casos_10f3, interpretar_10f3, NOMES

sys.path.insert(0, str(FPGA / "etapa10c"))
from gerar_hd import Programa, dados_kernel_referencia, empacotar, ler_palavras, serializar

REFERENCIA = FPGA / "etapa10e/hd_10e.mem"
VETORES = ETAPA / "fontes/vetores.asm"


def hashes_hardware(destino, nome):
    inventario = ETAPA.parent / "10f1/evidencias/sha256_base_10e.txt"
    registros = []
    for linha in inventario.read_text(encoding="utf8").splitlines():
        esperado, arquivo = linha.split(maxsplit=1)
        atual = digest(FPGA / arquivo)
        registros.append(dict(arquivo=arquivo, esperado=esperado, atual=atual))
    json_gravar(destino / nome, registros)
    if any(r["esperado"] != r["atual"] for r in registros):
        raise RuntimeError(f"Referência de hardware divergiu. Consulte {nome}")


def listar_assembly(texto):
    rotulos, instrucoes = {}, []
    for linha in texto.splitlines():
        linha = linha.split("#", 1)[0].strip()
        if linha.endswith(":"):
            rotulos[linha[:-1]] = len(instrucoes)
        elif linha:
            instrucoes.append(linha.split())
    return rotulos, instrucoes


def conferir_ligacao(texto, words):
    simbolos, instrucoes = listar_assembly(texto)
    prefixo, compilado = texto.split("# inicio do codigo C-\n", 1)
    tamanho_ligacao = len(listar_assembly(prefixo)[1])
    assert len(instrucoes) == len(words) <= 1024
    for rotulo, pc in (("_vetor_boot", 0), ("_vetor_retomada", 32), ("_vetor_irq", 40), ("_vetor_eret", 41)):
        assert simbolos[rotulo] == pc
    assert words[0] == (31 << 26) | simbolos["_kernel_boot"]
    assert words[32] == (31 << 26) | simbolos["_kernel_retomada"]
    assert words[40:42] == [0x4430004D, 0x9C000000]
    assert words[simbolos["_kernel_boot"]] == words[simbolos["_kernel_retomada"]] == 0x47D000FF
    assert min(simbolos[s] for s in ("main", "retomar")) >= tamanho_ligacao
    assert not any(w >> 26 == 38 for w in words)
    controle = []
    for pc, (campos, word) in enumerate(zip(instrucoes, words, strict=True)):
        mnemonico, *ops = campos
        if mnemonico in ("jump", "jal"):
            opcode = {"jump": 31, "jal": 33}[mnemonico]
            assert word >> 26 == opcode
            assert word & 0x3ffffff == simbolos[ops[0]]
            controle.append(dict(pc=pc, instrucao=mnemonico, alvo=simbolos[ops[0]]))
        elif mnemonico in ("beq", "bne", "bgt", "bge", "blt", "ble"):
            opcode = ("beq", "bne", "bgt", "bge", "blt", "ble").index(mnemonico) + 25
            alvo = pc + 1 + int(ops[2]) if ops[2].isdigit() else simbolos[ops[2]]
            assert word >> 26 == opcode and pc + 1 + (word & 0x3fff) == alvo < len(words)
            controle.append(dict(pc=pc, instrucao=mnemonico, alvo=alvo))
        elif mnemonico.startswith("config_"):
            comando = ("config_preparar", "config_publicar", "config_fase").index(mnemonico)
            fase = int(ops[1]) if comando == 2 else 0
            assert word == (40 << 26) | (1 << 24) | (comando << 22) | (int(ops[0][1:]) << 14) | fase
        elif mnemonico == "iniciar_usuario":
            assert word == 45 << 26
    fim_estatico = int(re.search(r"# dados estaticos: ultimo=(\d+)", texto)[1])
    return dict(compilado=len(words)-tamanho_ligacao, ligacao=tamanho_ligacao,
                total=len(words), maior_pc=len(words)-1, ultimo_estatico=fim_estatico,
                simbolos=simbolos, transferencias=controle), compilado


def compilar_kernel(exe, tmp, destino, nome, fonte):
    work = tmp / f"comp_{nome}"
    work.mkdir()
    log = destino / f"comp_{nome}.log"
    if executar([exe, "--profile", "kernel-so", "--kernel-link", VETORES, fonte], work, log):
        raise RuntimeError(f"Falha na compilação. Consulte {log}")
    asm = (work / "assembly_customizado.txt").read_text(encoding="utf8")
    binario = work / "codigo_binario.txt"
    words = palavras(binario)
    mapa, compilado = conferir_ligacao(asm, words)
    (destino / f"{nome}.ligado.asm").write_text(asm, encoding="utf8")
    (destino / f"{nome}.compilado.asm").write_text(compilado, encoding="utf8")
    shutil.copyfile(binario, destino / f"{nome}Bin.txt")
    shutil.copyfile(work / "codigo_intermediario.txt", destino / f"{nome}.ir.txt")
    json_gravar(destino / f"{nome}.simbolos.json", mapa)
    return words, mapa


def programas_aprovados():
    inventario = BASE3 / "evidencias/compilacao/inventario.json"
    dados = json.loads(inventario.read_text(encoding="utf8"))["programas"]
    programas = []
    for id_, nome in enumerate((*NOMES, "guarda"), 1):
        arquivo = (BASE3 / "evidencias/compilacao/guarda.bin.txt" if nome == "guarda"
                   else BASE3 / "binarios" / f"{nome}Bin.txt")
        words, hash_ = ler_palavras(arquivo)
        if hash_ != dados[nome]["sha256_binario"]:
            raise RuntimeError(f"SHA-256 diferente do aprovado: {arquivo}")
        programas.append(Programa(1 if nome == "guarda" else id_, nome, words, hash_))
    return dados, programas[:-1], programas[-1]


def gravar_imagem(destino, nome, kernel, programas):
    origem, _ = dados_kernel_referencia(REFERENCIA)
    imagem, manifesto = empacotar(kernel, origem, programas)
    conteudo = serializar(imagem)
    assert len(imagem) == 8192
    for p, item in zip(sorted(programas, key=lambda p: p.id), manifesto["programas"], strict=True):
        assert imagem[item["origem_hd"]:item["fim_exclusivo"]] == p.palavras
        assert item["id"] == p.id and item["sha256_binario"] == p.hash_binario
    json_gravar(destino / f"{nome}.json", manifesto)
    (destino / f"{nome}.mem").write_bytes(conteudo)
    return conteudo


def bancada_programas(tmp):
    base = (BASE3 / "testes/tb_programa10f3.v").read_text(encoding="utf8")
    monitor = (ETAPA / "testes/monitor_programas.vh").read_text(encoding="utf8")
    menu = '            $display("MENU PC'
    assert base.count("endmodule") == base.count(menu) == 1
    bancada = tmp / "tb_programas_10f4.v"
    base = base.replace(menu, "            conferir_kernel_final();\n" + menu)
    bancada.write_text(base.replace("endmodule", monitor + "\nendmodule"), encoding="utf8")
    return bancada


def avaliar(caso, d):
    if d["status_modelsim"] or d["motivo"] != "ENCERROU":
        return False
    if d["pc_fim"] != 32 or d["encerramentos"] != len(caso.programas):
        return False
    if len(d["guardas"]) != len(caso.falhas_pilha):
        return False
    menu = d.get("menu", {})
    if (menu.get("apresentados") != sum(map(len, caso.esperado)) or
        menu.get("fora_faixa") != sum(x > 99999999 for e in caso.esperado for x in e)):
        return False
    for nome, p, esperado in zip(caso.programas, d["processos"], caso.esperado, strict=True):
        if p["saidas"] != esperado or any(p[k] for k in ("overflow_alu", "underflow_alu", "overflow_buffer")):
            return False
        if esperado == [65537] and nome != "potencia" and (p["chamadas"] or p["vetor"]):
            return False
    if caso.grupo.startswith("concorrencia"):
        if not d["irqs"] or not d["retomadas_conferidas"]:
            return False
        if (d["cargas"] == 1) != (len(set(caso.programas)) == 1):
            return False
    return True


def rodar_programa(caso, tmp, destino, imagens, dados, mapa):
    work = tmp / caso.nome
    work.mkdir()
    shutil.copytree(tmp / "work", work / "work")
    manifesto = "hd_guarda" if "guarda" in caso.programas else "hd_10f4"
    (work / "hd_10e.mem").write_bytes(imagens[manifesto])
    entradas, config = [], []
    for i, (programa, valores) in enumerate(zip(caso.programas, caso.entradas, strict=True)):
        info = dados[programa]
        entradas.extend(valores + [0]*(12-len(valores)))
        config.extend([
            1 if programa == "guarda" else NOMES.index(programa)+1, len(valores), info["ultimo_estatico"],
            16 if programa in {"busca", "minmax", "pascal", "sort"} else -1, 38,
            info["pc_guarda"] if i in caso.falhas_pilha else -1, 243 if i in caso.falhas_pilha else -1,
        ])
    (work / "entradas.hex").write_text("".join(f"{x:04x}\n" for x in entradas+[0]*(120-len(entradas))),
                                       encoding="ascii")
    (work / "config.hex").write_text("".join(f"{x & 0xffffffff:08x}\n" for x in config+[0]*(70-len(config))),
                                     encoding="ascii")
    estresse = caso.nome == "somaAte_switch_max_10f3"
    args = dict(n=len(caso.programas), menu=1, sp=255, max_commits=800000 if estresse else 450000,
                max_ciclos=1450000 if estresse else 900000, ultimo_estatico=mapa["ultimo_estatico"],
                kernel_main=mapa["simbolos"]["main"], kernel_retomar=mapa["simbolos"]["retomar"])
    log = destino / f"{caso.nome}.log"
    meta = dict(caso=caso.nome, programas=caso.programas, entradas=caso.entradas,
                esperado=caso.esperado, quantum=caso.quantum, grupo=caso.grupo,
                manifesto=manifesto, limites=args, config=config, passou=False)
    try:
        cmd = [MODELSIM/"vsim.exe", "-c", "-voptargs=+acc", f"-gQUANTUM={caso.quantum}", "tb_programa10f3",
               *(f"+{k}={v}" for k, v in args.items()), "-do", "run -all; quit -f"]
        with log.open("wb") as arquivo:
            arquivo.write((subprocess.list2cmdline([str(p) for p in cmd]) + "\n").encode())
            arquivo.flush()
            # O máximo de somaAte simula mais de 600 mil ciclos de CPU.
            meta["status_modelsim"] = subprocess.run(
                cmd, cwd=work, stdout=arquivo, stderr=subprocess.STDOUT,
                timeout=480 if estresse else 120).returncode
        meta.update(interpretar_10f3(log))
        leitura = re.search(r"^# KERNEL PILHA (\d+) META (\d+) RESULTADOS (\d+)$",
                            log.read_text(errors="replace"), re.M)
        if leitura:
            meta["kernel"] = dict(zip(("pilha", "meta", "resultados"), map(int, leitura.groups()), strict=True))
        meta["passou"] = bool(leitura) and avaliar(caso, meta)
    except (ValueError, OSError, subprocess.TimeoutExpired) as erro:
        meta["erro_infraestrutura"] = str(erro)
    print(caso.nome, "PASS" if meta["passou"] else "FALHOU", meta.get("motivo", ""), flush=True)
    return meta


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--saida", type=Path, default=ETAPA)
    cli.add_argument("--jobs", type=int, default=4)
    cli.add_argument("--filtro", default=".*")
    cli.add_argument("--somente-build", action="store_true")
    args = cli.parse_args()
    saida = args.saida.resolve()
    compilacao, imagens_dir, sim = (saida / p for p in ("compilacao", "imagens", "evidencias/programas"))
    for pasta in (compilacao, imagens_dir, sim):
        pasta.mkdir(parents=True, exist_ok=True)
    tmp = Path(tempfile.mkdtemp(prefix="FPGA_10F4_"))
    hashes_hardware(imagens_dir, "sha256_hardware_antes.json")
    try:
        exe = build(tmp, compilacao)
        kernel, mapa = compilar_kernel(exe, tmp, compilacao, "kernel", ETAPA / "fontes/kernel.cm")
        dados, aprovados, guarda = programas_aprovados()
        imagens = {
            "hd_10f4": gravar_imagem(imagens_dir, "hd_10f4", kernel, aprovados),
            "hd_guarda": gravar_imagem(imagens_dir, "hd_guarda", kernel, [guarda, *aprovados[1:]]),
        }
        print(f"Kernel C-: {mapa['compilado']}, ligado: {mapa['total']}, maior PC: {mapa['maior_pc']}", flush=True)
        if args.somente_build:
            return
        casos = [c for c in casos_10f3() if re.search(args.filtro, c.nome)]
        if not casos:
            cli.error("Nenhum caso selecionado")
        (tmp / "bancadas").mkdir()
        bench = bancada_programas(tmp / "bancadas")
        preparar_modelsim(tmp, sim, bench)
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            resultados = list(pool.map(lambda c: rodar_programa(c, tmp, sim, imagens, dados, mapa), casos))
        json_gravar(sim / "resultados.json", dict(copia=str(tmp), sha256_bancada=digest(bench), casos=resultados))
        if not all(r["passou"] for r in resultados):
            raise SystemExit(1)
    finally:
        hashes_hardware(imagens_dir, "sha256_hardware_depois.json")


if __name__ == "__main__":
    main()
