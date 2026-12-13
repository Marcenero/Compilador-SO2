"""Exercita o front-end e o montador bios-so em diretórios temporários."""

import argparse
import json
from pathlib import Path
import subprocess
import tempfile


BIN = "codigo_binario.txt"
META = "bios.metadados.json"
SIMBOLOS = "bios.simbolos.json"
ARTEFATOS = (BIN, META, SIMBOLOS)


def verificar(executavel, pasta, fonte, texto, esperado=None, opcoes=()):
    for nome in ARTEFATOS:
        (pasta / nome).write_text("artefato anterior", encoding="ascii")
    (pasta / fonte).write_text(texto, encoding="ascii")
    result = subprocess.run([executavel, *opcoes, fonte], cwd=pasta,
                            capture_output=True)
    mensagem = result.stderr.decode(errors="replace")
    if esperado is not None:
        assert result.returncode == 1 and esperado in mensagem, (texto, mensagem)
        assert not (pasta / BIN).exists(), texto
        if fonte.endswith(".asm") or opcoes == ("--profile", "bios-so"):
            assert all(not (pasta / p).exists() for p in ARTEFATOS), texto
        return
    assert result.returncode == 0, (texto, mensagem)
    palavras = [int(p, 2) for p in (pasta / BIN).read_text().splitlines()]
    assert palavras and all(p >> 26 in {*range(18), *range(24, 32), 34, 35, 42, 44}
                            for p in palavras)
    meta = json.loads((pasta / META).read_text())
    assert meta["palavras"] == len(palavras)
    assert {int(pc) for pc in meta["falhas"]} == {i for i, p in enumerate(palavras) if p == 35 << 26}
    assert palavras[meta["bootload"]:meta["bootend"] + 1] == [44 << 26, 42 << 26]
    return palavras, meta


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("compilador", type=Path)
    cli.add_argument("montador", type=Path)
    cli.add_argument("--bios", type=Path)
    cli.add_argument("--vetores", type=Path, required=True)
    args = cli.parse_args()
    compiler = args.compilador.resolve()
    asm = args.montador.resolve()
    with tempfile.TemporaryDirectory(prefix="bios_compilador_") as tmp:
        pasta = Path(tmp)
        options = ("--profile", "bios-so")
        positive = """void main(void) {
            int a; int b; int r;
            a = 4294967295; b = 1;
            r = band(a, b) + bor(a, b) - bxor(a, b);
            r = bmove(r) * 2 / 1 % 3;
            r = (r == bslt(b, a)) + (r != b) + (a > b) + (a <= b);
            while (b < 5) { b = b + 1; }
            if (r >= b) bfalha(3);
        """ + "r = r + 1;" * 140 + "bcarregar(0); bfinalizar(); }"
        palavras, meta = verificar(compiler, pasta, "probe.cm", positive, opcoes=options)
        assert set(range(8)) | {9, 12, 15, 17, 24, 25, 26, 31, 34, 35, 42, 44} <= {
            p >> 26 for p in palavras
        }
        assert set(meta["falhas"].values()) == {3, 14}
        assert all((pasta / nome).stat().st_size > 0 for nome in (
            "ast.dot", "codigo_intermediario.txt", "assembly_customizado.txt"))

        locais = " ".join(f"int v{i};" for i in range(57))
        negativos = {
            "int global; void main(void) {}": "armazenamento fora",
            "void main(void) { int v[4]; v[0] = 1; }": "armazenamento fora",
            "void main(int x) {}": "bios-so",
            "int main(void) { return 1; }": "unica funcao",
            "void f(void) {} void main(void) {}": "unica funcao",
            "void f(void) {} void main(void) { f(); }": "chamada 'f' indisponivel",
            "void main(void) {" + locais + "int demais;}": "excesso de variaveis",
            "void main(void) {" + locais + "v0 = 1 + 2;}": "temporarios simultaneos",
            "void main(void) { bcarregar(1); bfinalizar(); }": "exige literal 0",
            "void main(void) { int x; x=0; bcarregar(x); }": "exige literal 0",
            "void main(void) { bfinalizar(0); }": "quantidade ou tipo",
            "void main(void) { bfalha(0); }": "literal de 1 a 14",
            "void main(void) { bfalha(15); }": "literal de 1 a 14",
            "void main(void) { bfalha(1+2); }": "literal de 1 a 14",
            "void main(void) { band(1); }": "quantidade ou tipo",
            "void main(void) { band(bfalha(1), 2); }": "argumento com tipo invalido",
            "void main(void) { bcarregar(0); }": "par consecutivo",
            "void main(void) { bfinalizar(); }": "par consecutivo",
            "void main(void) { bcarregar(0); bcarregar(0); bfinalizar(); }": "duplicado",
            "void main(void) { input(); }": "chamada 'input' indisponivel",
            "void main(void) { output(1); }": "chamada 'output' indisponivel",
            "void main(void) { kfase(1, 0); }": "chamada 'kfase' indisponivel",
            "void main(void) { syscall(4); }": "chamada 'syscall' indisponivel",
            "void main(void) { int a; a=4294967296; }": "literal fora de 32 bits",
        }
        for fonte, diagnostico in negativos.items():
            verificar(compiler, pasta, "probe.cm", fonte, diagnostico, options)
        for perfil in ("user", "user-so", "kernel-so"):
            opcoes = ("--profile", perfil)
            if perfil == "kernel-so":
                opcoes += ("--kernel-link", str(args.vetores.resolve()))
            for intrinseco in ("bcarregar(0)", "bfinalizar()", "bfalha(1)", "band(1,2)",
                               "bor(1,2)", "bxor(1,2)", "bmove(1)", "bslt(1,2)"):
                verificar(compiler, pasta, "probe.cm",
                          f"void main(void) {{ {intrinseco}; }}", "nao declarada", opcoes)

        comandos = {
            "load t1 1": "fora do contrato", "store t1 1": "fora do contrato",
            "loadI t1 t61": "fora do contrato", "storeI t1 t61": "fora do contrato",
            "loadD t1 t2 0": "fora do contrato", "storeD t1 t2 0": "fora do contrato",
            "jal 1": "fora do contrato", "jumpR t1": "fora do contrato",
            "in t2": "fora do contrato", "out t2": "fora do contrato",
            "iniciar_usuario 0": "fora do contrato", "eret": "fora do contrato",
            "syscall 4": "fora do contrato", "config_preparar t1": "exige kernel-so",
            "desconhecido": "opcode desconhecido", "move t60 t0": "registrador reservado",
            "move t64 t0": "registrador fora", "loadIM t1 16384": "imediato fora",
            "beq t1 t2 -1": "deslocamento", "beq t1 t2 16384": "deslocamento",
            "a: nop\nbeq t1 t2 a": "use JUMP", "jump 9999": "alvo de salto",
            "beq t1 t2 9999": "alvo de branch", "jump F": "rotulo inexistente",
            "bootload 1": "exige ID 0", "halt 1 12": "imediato 0",
            "halt 0 21": "codigo de 1 a 14",
            "jump fim\nbootload 0\nfim: bootend": "desvio direto para BOOTEND",
            "nop\n" * 1024: "limite de instrucoes",
        }
        for codigo, diagnostico in comandos.items():
            verificar(asm, pasta, "probe.asm", codigo + "\nhalt 0 14\n", diagnostico)
        verificar(asm, pasta, "probe.asm", "nop\n", "fluxo pode sair")
        verificar(asm, pasta, "probe.asm", "beq t1 t2 C\nhalt 0 1\nC: bootload 0\nbootend\n")
        if args.bios:
            verificar(compiler, pasta, "probe.cm", args.bios.read_text(encoding="ascii"), opcoes=options)
    print(f"PASS bios-so: sonda positiva, {len(negativos)} rejeicoes C-, 24 exclusoes de perfil, "
          f"{len(comandos) + 1} rejeicoes no montador e montagem positiva.")


if __name__ == "__main__":
    main()
