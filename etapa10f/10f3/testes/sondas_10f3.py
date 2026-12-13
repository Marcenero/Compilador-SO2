"""Compila, testa e arquiva as sondas de cada bloco da 10F.3."""

import argparse
import concurrent.futures
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

ETAPA = Path(__file__).resolve().parents[1]
BASE1 = ETAPA.parent / "10f1"
BASE2 = ETAPA.parent / "10f2"
sys.path.insert(0, str(BASE1 / "testes"))
from recompilar import RAIZ, UNIDADES, conferir_assembly, digest, executar, inventario, palavras
from simular import FPGA, MODELSIM, interpretar, json_gravar

A = (
    ("literais", ETAPA / "testes/sondas/literais.cm", [], [], [0, 1, 16383, 16384, 32767,
     65537, 99999999, 2147483647, 2147483648, 4294967295], 155, 0),
    ("relacoes", ETAPA / "testes/sondas/relacoes.cm", [], [], [1,0,1,1,1,1,0,8,10], 155, None),
    ("relacoes_contextos", ETAPA / "testes/sondas/relacoes_contextos.cm", [], [],
     [41]*4 + [14]*4 + [50]*4, 155, None),
    ("literal_16384", BASE1 / "testes/sondas/literal_16384.cm", [], [], [16384], 155, 0),
    ("relacional_valor", BASE1 / "testes/sondas/relacional_valor.cm", [], [], [1], 155, 0),
)
B = (
    ("aninhada", BASE1 / "testes/sondas/aninhada.cm", [], [], [50], 155, 50),
    ("fib_expressao", BASE1 / "testes/sondas/fib_expressao.cm", [], [6], [8], 155, 8),
    ("efeitos_chamadas", ETAPA / "testes/sondas/efeitos_chamadas.cm", [], [], [529,9,6,9], 155, None),
    ("vetores_chamadas", ETAPA / "testes/sondas/vetores_chamadas.cm", [], [], [7,7,46,7], 155, None),
    ("input_descartado", ETAPA / "testes/sondas/input_descartado.cm", [], [5,9], [9], 155, None),
    ("escopos", ETAPA / "testes/sondas/escopos.cm", [], [], [8,7,9], 155, None),
)
SO = ["--profile", "user-so"]
ANTIGAS = BASE1 / "testes/sondas"
NOVAS = ETAPA / "testes/sondas"
C = (
    ("retorno_padrao", ANTIGAS / "retorno.cm", [], [], [21], 155, 7),
    ("retorno_so", ANTIGAS / "retorno.cm", ["--profile","user","--so-exit"], [], [21], 155, 7),
    ("queda_so", ANTIGAS / "queda.cm", ["--so-exit"], [], [22], 155, 0),
    *B[:2],
    *A[2:],
    ("slot_p0", ANTIGAS / "retorno.cm", ["--data-slot","p0","--so-exit"], [], [21], 95, 7),
    ("slot_p1", ANTIGAS / "retorno.cm", ["--data-slot","p1","--so-exit"], [], [21], 191, 7),
    ("sem_sinal", ANTIGAS / "sem_sinal.cm", [], [], [2147483647,1,1], 155, 0),
    ("user_so_explicito", ANTIGAS / "retorno.cm", SO, [], [21], 255, 7),
    ("user_so_queda", ANTIGAS / "queda.cm", SO, [], [22], 255, 0),
    ("user_so_antecipado", NOVAS / "main_caminhos.cm", SO, [0], [10], 255, 20),
    ("user_so_segundo_retorno", NOVAS / "main_caminhos.cm", SO, [1], [11], 255, 21),
    ("user_so_caminho_queda", NOVAS / "main_caminhos.cm", SO, [2], [12], 255, 0),
    ("guarda_interna", NOVAS / "guarda.cm", SO, [4], [81], 255, 9),
    ("guarda_exata_recursao", NOVAS / "guarda.cm", SO, [5], [82], 255, 9),
    ("guarda_excede_recursao", NOVAS / "guarda.cm", SO, [6], [65538], 255, 65538),
    ("guarda_exata_frame", NOVAS / "fronteira_pilha.cm", SO, [], [77], 255, 5),
    ("vetores_user_so", NOVAS / "vetores_chamadas.cm", SO, [], [7,7,46,7], 255, 0),
)
NEGATIVOS = {
    "A": {
        "literal_excede": ("void main(void){ output(4294967296); }", "ERRO LEXICO"),
        "literal_gigante": ("void main(void){ output(99999999999999999999999999999); }", "ERRO LEXICO"),
        "caractere": ("void main(void){ @ output(1); }", "ERRO LEXICO"),
        "comentario": ("void main(void){} /*", "ERRO LEXICO"),
        "sintaxe": ("void main(void){ output(1) }", "ERRO SINTATICO"),
        "semantica": ("void main(void){ output(x); }", "ERRO SEMANTICO"),
        "sem_main": ("void outra(void){}", "ERRO SEMANTICO"),
        "ir_atribuicao": ("void main(void){ int x; output(x = 1); }", "ERRO IR"),
    },
    "B": {
        "aridade": ("int f(int a){return a;} void main(void){output(f());}", "ERRO SEMANTICO"),
        "tipo_arg": ("int f(int a[]){return a[0];} void main(void){output(f(1));}", "ERRO SEMANTICO"),
        "armazenamento_argumentos": ("void main(void){input(1);}", "ERRO SEMANTICO"),
        "retorno_tipo": ("int f(void){ int v[1]; return v; } void main(void){}", "ERRO SEMANTICO"),
    },
    "C": {
        "layout": ("int v[241]; void main(void){}", "memoria de dados insuficiente", *SO),
        "frame": ("void main(void){ int v[240]; v[0]=1; }", "frame minimo", *SO),
        "frame_combinado": ("int v[240]; void f(void){} void main(void){f();}", "frame minimo", *SO),
        "tamanho_codigo": ("void main(void){" + "output(0);"*520 + "}", "limite de instrucoes", *SO),
        "slot_user_so": ("void main(void){}", "--data-slot exige perfil user", *SO, "--data-slot", "p0"),
        "slot_vetor": ((RAIZ / "algoritmos/busca.cm").read_text(encoding="utf8"), "vetores nao sao suportados", "--data-slot", "p0"),
        "perfil_bios": ("void main(void){}", "ainda nao implementada", "--profile", "bios"),
        "perfil_kernel": ("void main(void){}", "ainda nao implementada", "--profile", "kernel"),
    },
}
MONTAGEM = {
    "opcode": "outro",
    "reg_vazio": "loadIM t 1",
    "reg_excede": "addi t64 t1 0",
    "imm14_excede": "loadIM t1 16384",
    "imm14_negativo": "multi t1 t1 -1",
    "imm14_desloca": "loadD t1 t2 16384",
    "imm20_excede": "load t1 1048576",
    "endereco_privado": "store t1 256",
    "imm26_excede": "syscall 67108864",
    "branch_atras": "inicio: nop\nbeq t0 t0 inicio",
    "branch_negativo": "beq t0 t0 -1",
    "branch_fora": "beq t0 t0 900",
    "branch_inexistente": "beq t0 t0 falta",
    "jump_fora": "jump 1024",
    "jal_fora": "jal 900",
    "rotulo_fim": "jump fim\nhalt\nfim:",
    "codigo_excede": "nop\n"*1025,
}


def build(tmp, saida):
    exe = tmp / "cminus.exe"
    if executar(["gcc", "-std=gnu11", "-Wall", "-Wno-unused-function", "-o", exe, *UNIDADES],
                RAIZ, saida / "build.log"):
        raise RuntimeError("Falha no build")
    return exe


def compilar(exe, tmp, destino, nome, fonte, opcoes):
    work = tmp / f"comp_{nome}"
    work.mkdir()
    log = destino / f"comp_{nome}.log"
    if executar([exe, *opcoes, fonte], work, log):
        raise RuntimeError(f"Falha de compilação. Consulte {log}")
    for origem, sufixo in (("assembly_customizado.txt", "asm"), ("codigo_binario.txt", "bin.txt"),
                           ("codigo_intermediario.txt", "ir.txt")):
        shutil.copyfile(work / origem, destino / f"{nome}.{sufixo}")
    binario = destino / f"{nome}.bin.txt"
    words = palavras(binario)
    if conferir_assembly(destino / f"{nome}.asm", words):
        raise RuntimeError(f"Truncamento em {nome}")
    return words


def negativos(bloco, exe, tmp, destino):
    medidas = []
    for nome, (texto, diagnostico, *opcoes) in NEGATIVOS[bloco].items():
        work = tmp / f"neg_{nome}"
        work.mkdir()
        fonte = work / f"{nome}.cm"
        fonte.write_text(texto + "\n", encoding="ascii")
        antiga = work / "codigo_binario.txt"
        antiga.write_text("111\n")
        log = destino / f"neg_{nome}.log"
        rc = executar([exe, *opcoes, fonte], work, log)
        medidas.append(dict(nome=nome, retorno=rc, passou=bool(rc and not antiga.exists()
                            and diagnostico in log.read_text(errors="replace"))))
        shutil.copyfile(fonte, destino / fonte.name)
    if bloco == "A":
        montar = tmp / "montar.exe"
        if executar(["gcc", "-std=gnu11", "-I", RAIZ, ETAPA / "testes/montar.c",
                     RAIZ / "geradorBinario.c", "-o", montar], tmp, destino / "montar_build.log"):
            raise RuntimeError("Falha no build do montador de teste")
        for nome, texto in MONTAGEM.items():
            fonte = destino / f"montagem_{nome}.asm"
            fonte.write_text(texto + "\nhalt\n", encoding="ascii")
            if nome == "rotulo_fim":
                fonte.write_text(texto + "\n", encoding="ascii")
            antiga = tmp / f"{nome}.bin"
            antiga.write_text("111\n")
            log = destino / f"montagem_{nome}.log"
            rc = executar([montar, fonte, antiga], tmp, log)
            medidas.append(dict(nome=nome, retorno=rc, passou=bool(rc and not antiga.exists()
                                and "ERRO MONTAGEM" in log.read_text(errors="replace"))))
        fonte = destino / "montagem_codigo_1024.asm"
        fonte.write_text("nop\n"*1023 + "halt\n", encoding="ascii")
        binario = destino / "montagem_codigo_1024.bin.txt"
        rc = executar([montar, fonte, binario], tmp, destino / "montagem_codigo_1024.log")
        medidas.append(dict(nome="codigo_1024", retorno=rc, passou=not rc and len(palavras(binario)) == 1024))
        for nome in ("codigo_intermediario.txt", "assembly_customizado.txt", "codigo_binario.txt"):
            work = tmp / f"bloqueio_{nome}"
            work.mkdir()
            (work / nome).mkdir()
            log = destino / f"bloqueio_{nome}.log"
            rc = executar([exe, ETAPA / "testes/sondas/literais.cm"], work, log)
            medidas.append(dict(nome=nome, retorno=rc, passou=bool(rc and "ERRO" in log.read_text(errors="replace").upper()
                                and not (work / "codigo_binario.txt").is_file())))
    return medidas


def preparar_modelsim(tmp, destino, bench_origem):
    subprocess.run([sys.executable, "-B", FPGA / "etapa10e/validar_10e.py", "preparar", tmp / "fontes"], check=True)
    base = tmp / "fontes/etapa10e"
    fontes = [(base / f).resolve() for f in re.findall(
        r"^set_global_assignment -name VERILOG_FILE (.+)$", (base / "etapa10e.qsf").read_text(), re.M)]
    bench = tmp / bench_origem.name
    shutil.copyfile(bench_origem, bench)
    for ferramenta, opcoes in (("vlib", ["work"]), ("vlog", ["-sv", "+define+SIMULATION", *fontes, bench])):
        if executar([MODELSIM / f"{ferramenta}.exe", *opcoes], tmp, destino / f"{ferramenta}.log"):
            raise RuntimeError(f"{ferramenta} falhou")


def executar_sondas(bloco, destino, casos, tmp, exe):
    sys.path.insert(0, str(FPGA / "etapa10c"))
    from gerar_hd import Programa, dados_kernel_referencia, empacotar, serializar, ler_palavras
    base = FPGA / "etapa10e/hd_10e.mem"
    origem, kernel = dados_kernel_referencia(base)
    nominal, _ = ler_palavras(base)
    cargas = []
    for nome, fonte, opcoes, _, _, _, _ in casos:
        words = compilar(exe, tmp, destino, nome, fonte, opcoes)
        cargas.append((nome, words))
    topo = "tb_programa10f3" if bloco == "C" else "tb_programa10f2"
    preparar_modelsim(tmp, destino, (ETAPA if bloco == "C" else BASE2) / f"testes/{topo}.v")

    def testar(item):
        (nome, _, opcoes, ins, exp, sp, ret), (_, words) = item
        work = tmp / f"sim_{nome}"
        work.mkdir()
        shutil.copytree(tmp / "work", work / "work")
        programas = [Programa(1, nome, words, digest(destino / f"{nome}.bin.txt"))]
        for id_ in range(2, 11):
            inicio, tamanho = nominal[5*id_+2:5*id_+4]
            programas.append(Programa(id_, f"referencia_{id_}", nominal[inicio:inicio+tamanho]))
        imagem, manifesto = empacotar(kernel, origem, programas)
        (work / "hd_10e.mem").write_bytes(serializar(imagem))
        json_gravar(destino / f"hd_{nome}.json", manifesto)
        total_entradas = 120 if bloco == "C" else 24
        (work / "entradas.hex").write_text("".join(f"{n:04x}\n" for n in ins+[0]*(total_entradas-len(ins))),
                                           encoding="ascii")
        info = inventario(words)
        args = dict(n=1, menu=1, sp=sp, max_commits=150000, max_ciclos=480000)
        falha = nome == "guarda_excede_recursao"
        if bloco == "C":
            asm = (destino / f"{nome}.asm").read_text(encoding="utf8")
            teto = int(re.search(r"# dados estaticos: ultimo=(\d+)", asm)[1])
            op = 38 if "--so-exit" in opcoes or "user-so" in opcoes else 35
            config = [1,len(ins),teto,-1,op,len(words)-1 if falha else -1,243 if falha else -1] + [0]*63
            (work / "config.hex").write_text("".join(f"{n & 0xffffffff:08x}\n" for n in config), encoding="ascii")
        else:
            args.update(id0=1, id1=0, n0=len(ins), n1=0, estatico0=max(info["diretos"], default=15),
                        estatico1=-1, vetor0=-1, vetor1=-1)
        log = destino / f"sim_{nome}.log"
        rc = executar([MODELSIM / "vsim.exe", "-c", "-voptargs=+acc", topo,
                       *(f"+{k}={v}" for k,v in args.items()), "-do", "run -all; quit -f"], work, log)
        try:
            resultado = interpretar(log)
        except ValueError as erro:
            return dict(nome=nome, passou=False, erro=str(erro))
        retornos = [int(n) for n in re.findall(r"^ENCERROU .* RET (\d+)$", "\n".join(resultado["eventos"]), re.M)]
        texto_log = log.read_text(errors="replace")
        piso = resultado["processos"][0]["piso_pilha"]
        passou = (not rc and resultado["motivo"] == "ENCERROU" and
                  resultado["processos"][0]["saidas"] == exp and
                  (ret is None or retornos == [ret]) and
                  "# MENU PC 163" in texto_log and (not falha or "# GUARDA PID 0" in texto_log) and
                  (nome != "guarda_exata_frame" or piso == 255) and
                  (nome != "guarda_exata_recursao" or piso == 245))
        return dict(nome=nome, opcoes=opcoes, esperado=exp, passou=passou, **resultado)

    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        return list(pool.map(testar, zip(casos, cargas, strict=True)))


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("bloco", choices=("A","B","C"))
    cli.add_argument("--saida", type=Path)
    cli.add_argument("--somente-negativos", action="store_true")
    args = cli.parse_args()
    destino = (args.saida or ETAPA / f"evidencias/bloco_{args.bloco.lower()}").resolve()
    destino.mkdir(parents=True, exist_ok=True)
    tmp = Path(tempfile.mkdtemp(prefix=f"FPGA_10F3{args.bloco}_"))
    exe = build(tmp, destino)
    medidas = negativos(args.bloco, exe, tmp, destino)
    if not args.somente_negativos:
        medidas += executar_sondas(args.bloco, destino, {"A":A,"B":B,"C":C}[args.bloco], tmp, exe)
    json_gravar(destino / "resultados.json", medidas)
    for m in medidas:
        print(m["nome"], "PASS" if m["passou"] else "FALHOU", flush=True)
    if not all(m["passou"] for m in medidas):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
