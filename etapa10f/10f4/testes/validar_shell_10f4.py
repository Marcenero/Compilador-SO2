"""Reproduz os cinco ensaios de shell 10E e mede os dois kernels no ModelSim."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from contextlib import chdir
import importlib
from pathlib import Path
import re
import shutil
import sys
import tempfile

from validar_10f4 import (ETAPA, FPGA, MODELSIM, REFERENCIA, Programa, build, compilar_kernel,
                         dados_kernel_referencia, executar, gravar_imagem, hashes_hardware, json_gravar,
                         ler_palavras, preparar_modelsim, programas_aprovados)


def preparar_shell(tmp, destino):
    tmp.mkdir()
    log = destino / "preparar.log"
    if executar([sys.executable, "-B", FPGA / "etapa10e/validar_10e.py", "preparar", tmp / "fontes"], tmp, log):
        raise RuntimeError(f"Falha ao preparar a cópia 10E. Consulte {log}")
    pasta = tmp / "fontes/etapa10e"
    sys.path.insert(0, str(pasta))
    shell = importlib.import_module("testar_shell")
    bancada = pasta / "tb_shell10e.v"
    texto = bancada.read_text(encoding="utf8")
    trecho = (ETAPA / "testes/monitor_shell.vh").read_text(encoding="utf8")
    ancora = "        end\n        if (FIXTURE) begin"
    assert texto.count(ancora) == texto.count("endmodule") == 1
    texto = texto.replace(ancora, "            medir_shell();\n" + ancora)
    bancada.write_text(texto.replace("endmodule", trecho + "\nendmodule"), encoding="utf8")
    return shell


def rodar_shell(shell, nome, quantum, imagem, destino, imagens, dirigido=False):
    base = shell.HERE
    (base / "hd_10e.mem").write_bytes(imagem)
    pasta = base / nome
    try:
        with chdir(base):
            shell.caso(nome, quantum, dirigido)
    finally:
        for arquivo in pasta.glob("*.log"):
            shutil.copyfile(arquivo, destino / f"{nome}_{arquivo.name}")
    if dirigido:
        palavras, _ = ler_palavras(pasta / "hd_10e.mem")
        programas = []
        for id_ in range(1, 6):
            inicio, tamanho = palavras[id_*5+2:id_*5+4]
            programas.append(Programa(id_, f"fixture_{id_}", palavras[inicio:inicio+tamanho]))
        _, kernel = dados_kernel_referencia(pasta / "hd_10e.mem")
        assert imagem != (pasta / "hd_10e.mem").read_bytes()
        assert gravar_imagem(imagens, "hd_dirigido", kernel, programas) == (pasta / "hd_10e.mem").read_bytes()
    log = destino / f"{nome}_vsim.log"
    texto = log.read_text(errors="replace")
    perfil = [{k: int(v) for k, v in re.findall(r"(\w+)=(\d+)", linha)}
              for linha in re.findall(r"^# PERFIL (.*)$", texto, re.M)]
    rodadas = 1 if dirigido else 2 if quantum == 4 else 5
    assert len(perfil) == rodadas and all(
        min(r[k] for k in ("quantidade_id", "id_publicar", "publicar_usuario", "trap_tela", "fim_menu")) > 0
        for r in perfil)
    return dict(nome=nome, quantum=quantum, rodadas=perfil, passou=True, log=log.name)


def opcode(op, reg=0, im=0):
    return (op << 26) | (reg << 20) | im


def esparso(exe, tmp, destino, imagens):
    # A bancada varia somente a seleção inicial. O restante da sessão e da
    # apresentação usa as mesmas funções C- da imagem nominal.
    base = (ETAPA / "fontes/kernel.cm").read_text(encoding="utf8")
    fonte = tmp / "esparso.cm"
    fonte.write_text(base[:base.index("void main(void)")] + """void main(void) {
    kfase(1, 0);
    input();
    kpreparar(162);
    kpreparar(27);
    kpreparar(274);
    kpreparar(18);
    kpreparar(147);
    kpublicar(0);
    kpublicar(770);
    mascara = 514;
    ids[1] = 2;
    ids[9] = 3;
    kfase(4, 0);
    kpublicar(mascara);
    kiniciar();
}
""", encoding="ascii")
    shutil.copyfile(fonte, destino / fonte.name)
    kernel, mapa = compilar_kernel(exe, tmp, destino, "esparso", fonte)
    sujo = [opcode(17, 1, 77), opcode(37, 1), opcode(17, 61, 5),
            opcode(17, 60, 1234), opcode(17, 63, 4321), opcode(17, 0, 999), opcode(38, im=4)]
    programas = [Programa(2, "vazio", [opcode(38, im=4)]), Programa(3, "banco_sujo", sujo)]
    imagem = gravar_imagem(imagens, "hd_esparso", kernel, programas)
    return "esparso", imagem, mapa


def guarda(exe, tmp, destino, imagens):
    kernel, mapa = compilar_kernel(exe, tmp, destino, "guarda_kernel", ETAPA / "testes/guarda_kernel.cm")
    imagem = gravar_imagem(imagens, "hd_guarda_kernel", kernel, [])
    return "guarda_kernel", imagem, mapa


def rodar_privilegiado(caso, tmp, destino):
    nome, imagem, mapa = caso
    pasta = tmp / nome
    pasta.mkdir()
    shutil.copytree(tmp / "work", pasta / "work")
    (pasta / "hd_10e.mem").write_bytes(imagem)
    bench = "tb_privilegiado10f4"
    log = destino / f"{nome}.log"
    args = []
    if nome == "guarda_kernel":
        args = ["-gGUARDA=1", f"+ultimo_estatico={mapa['ultimo_estatico']}",
                f"+pc_guarda={mapa['simbolos']['_kernel_pilha_sem_espaco']}"]
    rc = executar([MODELSIM/"vsim.exe", "-c", "-voptargs=+acc", bench, *args,
                  "-do", "run -all; quit -f"], pasta, log)
    texto = log.read_text(errors="replace")
    passou = rc == 0 and "# PASS " in texto and "Errors: 0" in texto
    return dict(nome=nome, quantum=4, passou=passou, log=log.name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--saida", type=Path, default=ETAPA)
    args = parser.parse_args()
    saida = args.saida.resolve()
    destino = saida / "evidencias/shell"
    imagens = saida / "imagens"
    for diretorio in (destino, imagens):
        diretorio.mkdir(parents=True, exist_ok=True)
    tmp = Path(tempfile.mkdtemp(prefix="FPGA_10F4S_"))
    hashes_hardware(destino, "sha256_hardware_antes.json")
    try:
        exe = build(tmp, destino)
        kernel, _ = compilar_kernel(exe, tmp, destino, "kernel", ETAPA / "fontes/kernel.cm")
        _, aprovados, _ = programas_aprovados()
        _, antigo = dados_kernel_referencia(REFERENCIA)
        nominal = gravar_imagem(imagens, "hd_10f4_shell", kernel, aprovados)
        controle = gravar_imagem(imagens, "hd_controle_10e_10f3", antigo, aprovados)
        provas = [esparso(exe, tmp, destino, imagens), guarda(exe, tmp, destino, imagens)]
        preparar_modelsim(tmp, destino, ETAPA / "testes/tb_privilegiado10f4.v")
        with ThreadPoolExecutor(max_workers=2) as pool:
            resultados = list(pool.map(lambda c: rodar_privilegiado(c, tmp, destino), provas))
        json_gravar(destino / "resultados.json", dict(copia=str(tmp), casos=resultados))
        shell = preparar_shell(tmp / "fontes_shell", destino)
        for nome, quantum, imagem, dirigido in (
            ("nominal_512", 512, nominal, False),
            ("nominal_4", 4, nominal, False),
            ("nominal_1024", 1024, nominal, False),
            ("dirigido", 4, nominal, True),
            ("controle_10e_512", 512, controle, False),
        ):
            resultados.append(rodar_shell(shell, nome, quantum, imagem, destino, imagens, dirigido))
            json_gravar(destino / "resultados.json", dict(copia=str(tmp), casos=resultados))
        if not all(r["passou"] for r in resultados):
            raise SystemExit(1)
    finally:
        hashes_hardware(destino, "sha256_hardware_depois.json")


if __name__ == "__main__":
    main()
