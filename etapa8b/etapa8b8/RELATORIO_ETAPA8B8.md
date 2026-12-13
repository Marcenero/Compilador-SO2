# Etapa 8B.8 — encerramento opt-in de main

## Resultado

**PASSOU para os cenários especificados:** `--so-exit` encaminha retornos de `main` e término normal de `void main` a `syscall 4`, mantendo funções auxiliares e a geração histórica. O trap foi observado em modo usuário no RTL simulado e o escalonador marcou P0 finalizado. Nenhum RTL, BIOS, kernel, escalonador, ISA, QSF, SDC, `.mem` histórico ou testbench histórico foi modificado.

Uso: `cminus --profile user --so-exit programa.cm`. `--profile user` é opcional porque é o padrão. `--so-exit` repetido, com `bios`/`kernel`, com perfil inválido ou opção desconhecida é rejeitado antes de gerar arquivos. Sem `--so-exit`, as saídas históricas são preservadas. A opção destina-se a código que será executado **em modo usuário pelo SO**, não a código executado em kernel ou BIOS.

## Causa e estratégia

O prólogo histórico faz `jump main`, portanto não grava endereço de retorno em `t63`; o banco inicia zerado. Na 8B.7, `return` em `main` gerou `jumpR t63` e observou-se salto a PC 0 em modo usuário, sem encerramento. `jal` de uma chamada dentro de `main` também sobrescreve `t63`, de modo que trocar o prólogo por `jal main` sem mais mudanças não é solução demonstrada.

Com a opção ativa, `return` em `main` primeiro mantém o tratamento existente do valor em `t62`, depois gera `jump _so_exit_main`. Ao final de `main` o gerador emite `_so_exit_main: syscall 4`: tanto retornos explícitos quanto a queda normal do fim de `main` chegam ao epílogo. Ele fica imediatamente antes do fim da função, inclusive quando há outra função depois, evitando queda de `main` para ela. Funções auxiliares mantêm sua sequência anterior de retorno `popRA`/`jumpR t63`. O epílogo não lê `t63` nem altera `t62`.

O label reservado contém sublinhados, que não fazem parte da regra de identificador C- `[a-zA-Z][a-zA-Z0-9]*`; labels intermediários gerados são `L` seguido de número. Portanto esse label não colide com os nomes de função ou labels gerados pelo fluxo C- atual. É um único label por compilação; não se pretende reservar esse nome em Assembly externo arbitrário.

Exemplo para `int main(void) { return 12; }`, antes:

```asm
loadIM t61 155
jump main
main:
loadIM t62 12
jumpR t63
halt
```

Com `--so-exit`:

```asm
loadIM t61 155
jump main
main:
loadIM t62 12
jump _so_exit_main
_so_exit_main:
syscall 4
halt
```

Os arquivos `.asm` em `etapa8b8/` preservam os comentários e conteúdo exato anterior e novo; o trecho acima omite comentários. Em origem 64, o salto explícito vai para PC 68. A cópia histórica mantém o `halt` final do arquivo; o epílogo opt-in é executado antes dele.

## Arquivos

Alterados: `cminusSintSem.y` e `cminus.tab.c` (opção e encaminhamento); `geradorAssembly.c` e `.h` (geração opt-in, com API antiga mantida); `README.md` (uso). Já havia modificações locais anteriores a esta etapa. Foram criados nesta pasta os fontes de teste `.cm`, Assemblies anteriores e novos, binários montados em origem 64, logs individuais ModelSim, `tb_8b8.v`, `testar_8b8.py`, `regressoes_8b8.py`, `regressoes_8b8.log` e cópias pré-8B.8 do driver, gramática e gerador de Assembly.

O parser gerado existente foi atualizado junto com a gramática. A regeneração completa do parser continua pendente no ambiente: o Bison disponível é 2.4.1, enquanto o arquivo gerado existente identifica Bison 3.8.2. Os testes compilaram o arquivo gerado existente com GCC MinGW.

## Simulação e resultados

`python etapa8b/etapa8b8/testar_8b8.py` compila o driver anterior e o atual, confere a compatibilidade, gera Assembly, monta em 64 com a API da 8B, cria imagem experimental com o empacotador da 8B e executa o RTL atual no ModelSim (`vlog -sv` e `vsim -c`, bancada nova `tb_8b8.v`). A imagem preserva kernel/tratadores e P1 históricos; P0 ocupa no máximo 64–127. A bancada confere o conteúdo carregado e cada instrução de P0, verifica retorno de auxiliares a `t63`, opcode `syscall 4`, PC do epílogo, valor `t62` quando aplicável, estado finalizado e modo kernel. O limite é 3.000.000 ciclos de 50 MHz. Os logs individuais contêm PC, instrução, t61/t62/t63 e eventos de trap. Os testes ocorreram com o Round Robin existente de dois processos, não com uma nova política de processo único.

| Teste | Resultado e evidência |
|---|---|
| T8B8-01 `retorno.cm` | PASSOU: `return 12`, salto ao epílogo PC 68, syscall em modo usuário com `t62=12` e `t63=0`; `retorno.log`. |
| T8B8-02 `voidmain.cm` | PASSOU: execução normal, RAM[16]=12 e syscall em PC 71; `voidmain.log`. Adicionalmente `voidret.cm` testa `return;`, syscall em 67. |
| T8B8-03 `funcao.cm` | PASSOU: `main` chama `dobro(6)`, retorna 12 e termina via syscall no PC 83 com `t62=12`, mesmo com `t63=80`; `funcao.log`. |
| T8B8-04 auxiliares | PASSOU: `jumpR t63` retornou ao destino observado. Teste adicional `aninhado.cm` executou duas chamadas aninhadas, com retornos a 87 e 98 e syscall em PC 101 com `t62=7`; `aninhado.log`. |
| T8B8-05 condicionais | PASSOU: `cond_true.cm` retorna 12 e `cond_false.cm` retorna 33; ambos chegam à syscall em PC 74. Logs respectivos. |
| T8B8-06 origem 64 | PASSOU: montador com origem 64, palavras carregadas comparadas e saltos ao epílogo observados. `main_primeiro.cm` testa adicionalmente `main` antes de outra função, sem queda acidental. |
| T8B8-07 syscall | PASSOU: palavra `98000004` reconhecida em modo usuário, trap observado e processo 0 finalizado em modo kernel. Logs de cada cenário. |
| T8B8-08 regressão | PASSOU: os dez `algoritmos/*.cm` geraram intermediário, Assembly e binário byte a byte iguais ao compilador pré-8B.8 com perfil user. |
| T8B8-09 regressões | PASSOU: `python etapa8b/etapa8b8/regressoes_8b8.py` repetiu em cópias temporárias as simulações 8B.7 (incluindo detecção da falha histórica no modo sem opção), 8B.6, 8A, 8B, dez programas e 6D.3 histórica e reconstruída. Evidência `regressoes_8b8.log`. |
| T8B8-10 opções | PASSOU: opções repetidas, perfis incompatíveis/inválidos e opções desconhecidas foram rejeitados sem sobrescrever arquivo preexistente. |

## Limitações

O teste confirma a preservação de `t62` **até o trap**, não uma ABI de código de saída disponível ao kernel ou a outro processo; o RTL de encerramento atual identifica a causa e não define coleta do retorno C-. O modo padrão continua apresentando a limitação histórica de `return` explícito de `main`. Os testes de chamada não provam recursão ou concorrência arbitrária, e RAM de dados/pilha permanecem compartilhadas. Branches negativos, isolamento e perfis C- BIOS/kernel permanecem pendentes. A simulação não substitui validação física na FPGA e não inicia a Etapa 8C.
