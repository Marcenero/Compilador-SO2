"""Verifica a fronteira kernel-so e compara os dez binários de usuário byte a byte."""

import argparse
from pathlib import Path
import tempfile

from validar_10f4 import (ETAPA, RAIZ, SO, VETORES, build, compilar_kernel, digest,
                         executar, json_gravar, palavras, programas_aprovados)


def negativo(exe, tmp, destino, nome, codigo, opcoes, diagnostico):
    work = tmp / nome
    work.mkdir()
    fonte = work / "teste.cm"
    fonte.write_text(codigo + "\n", encoding="ascii")
    binario = work / "codigo_binario.txt"
    binario.write_text("111\n", encoding="ascii")
    log = destino / f"{nome}.log"
    rc = executar([exe, *opcoes, fonte], work, log)
    return dict(nome=nome, passou=bool(rc and not binario.exists() and
                                     diagnostico in log.read_text(errors="replace")))


def testar_cli(exe, tmp, destino):
    kernel = ["--profile", "kernel-so", "--kernel-link", VETORES]
    prefixo = "void retomar(void){} "
    for chamada in ("kpreparar(1)", "kpublicar(1)", "kfase(1,0)", "kiniciar()", "kler(896)"):
        nome = chamada.split("(")[0]
        yield negativo(exe, tmp, destino, f"user_so_{nome}", f"void main(void){{{chamada};}}",
                       SO, "nao declarada")
    for nome, codigo, opcoes, erro in (
        ("sem_ligacao", prefixo + "void main(void){}", ["--profile", "kernel-so"], "obrigatorio"),
        ("ligacao_user", "void main(void){}", [*SO, "--kernel-link", VETORES], "exclusivo"),
        ("kernel_so_exit", prefixo + "void main(void){}", [*kernel, "--so-exit"], "exige perfil user"),
        ("kernel_slot", prefixo + "void main(void){}", [*kernel, "--data-slot", "p0"], "exige perfil user"),
        ("sem_retomar", "void main(void){}", kernel, "exige void retomar"),
        ("retomar_param", "void retomar(int n){} void main(void){}", kernel, "retomar nao recebe"),
        ("fase_variavel", prefixo + "void main(void){int f; f=1; kfase(f,0);}", kernel, "exige literal"),
        ("fase_zero", prefixo + "void main(void){kfase(0,0);}", kernel, "exige literal"),
        ("fase_nove", prefixo + "void main(void){kfase(9,0);}", kernel, "exige literal"),
        ("fase_tipo", prefixo + "void main(void){int v[1]; kfase(1,v);}", kernel, "tipo invalido"),
        ("ler_aridade", prefixo + "void main(void){output(kler());}", kernel, "quantidade ou tipo"),
    ):
        yield negativo(exe, tmp, destino, nome, codigo, opcoes, erro)


def testar_montagem(tmp, destino, words):
    exe = tmp / "montar_perfil.exe"
    if executar(["gcc", "-std=gnu11", "-I", RAIZ, ETAPA / "testes/montar_perfil.c",
                 RAIZ / "geradorBinario.c", "-o", exe], tmp, destino / "build_montar.log"):
        raise RuntimeError("Falha no build do montador de teste")
    ligado = (destino / "kernel.ligado.asm").read_text(encoding="utf8")
    exato = ligado + "nop\n" * (1024 - len(words))
    for nome, perfil, codigo, erro in (
        ("vetor_32_incorreto", "kernel-so", ligado.replace("jump _kernel_retomada", "nop"), "vetores"),
        ("vetor_irq_incorreto", "kernel-so", ligado.replace("loadIM t3 77", "loadIM t3 78"), "vetores"),
        ("vetor_eret_incorreto", "kernel-so", ligado.replace("\neret\n", "\nnop\n"), "vetores"),
        ("config_reg_invalido", "kernel-so", ligado + "config_preparar t64\n", "operandos invalidos"),
        ("config_fase_invalida", "kernel-so", ligado + "config_fase t0 9\n", "operandos invalidos"),
        ("catalogo_imediato", "kernel-so", ligado + "iniciar_usuario 1\n", "imediato zero"),
        ("syscall_kernel", "kernel-so", ligado + "syscall 4\n", "fora do contrato"),
        ("eret_fora_vetor", "kernel-so", ligado + "eret\n", "fora do contrato"),
        ("direto_fisico_fora", "kernel-so", ligado + "load t0 4096\n", "fora da RAM"),
        ("direto_fisico_valido", "kernel-so", ligado + "load t0 896\n", None),
        ("kernel_1024", "kernel-so", exato, None),
        ("kernel_1025", "kernel-so", exato + "nop\n", "limite de instrucoes"),
        ("user_montar_config", "user-so", "config_fase t0 1\nhalt\n", "exige kernel-so"),
        ("user_montar_partida", "user-so", "iniciar_usuario 0\nhalt\n", "privilegiada"),
        ("user_montar_eret", "user-so", "eret\nhalt\n", "privilegiada"),
    ):
        fonte = tmp / f"{nome}.asm"
        fonte.write_text(codigo, encoding="ascii")
        binario = tmp / f"{nome}.bin"
        binario.write_text("111\n", encoding="ascii")
        log = destino / f"{nome}.log"
        rc = executar([exe, perfil, fonte, binario], tmp, log)
        if erro:
            passou = bool(rc and not binario.exists() and erro in log.read_text(errors="replace"))
        else:
            tamanho = 1024 if nome == "kernel_1024" else len(words) + 1
            passou = not rc and len(palavras(binario)) == tamanho
        yield dict(nome=nome, passou=passou)


def comparar_aprovados(exe, tmp, destino):
    inventario, aprovados, _ = programas_aprovados()
    for p in aprovados:
        fonte = RAIZ / inventario[p.nome]["fonte"]
        assert digest(fonte) == inventario[p.nome]["sha256_fonte"]
        work = tmp / f"user_{p.nome}"
        work.mkdir()
        rc = executar([exe, *SO, fonte], work, destino / f"user_{p.nome}.log")
        recompilado = digest(work / "codigo_binario.txt") if rc == 0 else None
        yield dict(id=p.id, nome=p.nome, aprovado=p.hash_binario, recompilado=recompilado,
                   passou=recompilado == p.hash_binario)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--saida", type=Path, default=ETAPA)
    args = parser.parse_args()
    destino = args.saida.resolve() / "evidencias/compilador"
    destino.mkdir(parents=True, exist_ok=True)
    tmp = Path(tempfile.mkdtemp(prefix="FPGA_10F4C_"))
    exe = build(tmp, destino)
    words, _ = compilar_kernel(exe, tmp, destino, "kernel", ETAPA / "fontes/kernel.cm")
    cli = list(testar_cli(exe, tmp, destino))
    montagem = list(testar_montagem(tmp, destino, words))
    hashes = list(comparar_aprovados(exe, tmp, destino))
    json_gravar(destino / "resultados.json", dict(cli=cli, montagem=montagem, hashes=hashes))
    for teste in (*cli, *montagem, *hashes):
        print(teste["nome"], "PASS" if teste["passou"] else "FALHOU")
    if not all(t["passou"] for t in (*cli, *montagem, *hashes)):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
