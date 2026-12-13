# Etapa 8B.6 — execução de C- no processador simulado

## Resultado

**PASSOU para o programa específico de cálculo e encerramento por HALT.** O compilador C- atual gerou o programa, o montador posicionou-o em 64, o empacotador criou imagens experimentais, a BIOS existente carregou a imagem, e a CPU executou as instruções no ModelSim. A RAM de dados recebeu 12 em `mem[16]`; o SO reconheceu o HALT do processo 0 e os dois processos históricos atingiram o estado finalizado, com PC de kernel 32.

Este cenário usa a configuração existente de dois processos e Round Robin da 6D.3. Não demonstra uma política nova para processo único, nem execução geral de programas C-, BIOS em C- ou kernel em C-.

## Arquivos

Novos nesta pasta: `calculo.cm`, `retorno_main.cm`, `assembly_customizado.txt`, `codigo_intermediario.txt`, `codigo_binario.txt` (origem padrão 0), `programa_64.bin.txt`, `retorno_main.asm`, `ram_8b6.mem`, `hd_8b6.mem`, `tb_cminus_8b6.v`, `executar_8b6.py`, `regressoes_8b6.py`, `modelsim_8b6.log`, `regressao_8b6.log` e este relatório. Os arquivos `.mem` aqui são **novos e experimentais**. Nenhum fonte existente do compilador foi modificado nesta etapa. Nenhum RTL, BIOS, kernel, escalonador, QSF, SDC, imagem histórica ou testbench histórico foi modificado.

## Código C- e instruções

`calculo.cm`:

```c
void main(void) {
    int resultado;
    resultado = 7 + 5;
}
```

O Assembly gerado é idêntico ao arquivo `assembly_customizado.txt`. A seguinte tabela mostra **a montagem em origem 64**; o arquivo `codigo_binario.txt` separado é a saída padrão da compilação em origem 0 e não é usado como código de P0 no teste.

| PC | Assembly | Palavra hexadecimal |
|---:|---|---|
| 64 | `loadIM t61 155` | `47d0009b` |
| 65 | `jump main` | `7c000042` |
| 66 | `loadIM t0 7` | `44000007` |
| 67 | `loadIM t1 5` | `44100005` |
| 68 | `add t3 t0 t1` | `00300100` |
| 69 | `move t0 t3` | `6000c000` |
| 70 | `store t0 16` | `4c000010` |
| 71 | `halt` | `8c000000` |

`jump main` é o único destino de código absoluto e aponta para 66 após montagem com origem. Não há `jal`, branch, salto numérico ou acesso indireto neste programa. Os números 155, 7, 5 e 16 são fixos: 155 inicializa a pilha, 7 e 5 são constantes, e 16 é endereço de dados atribuído à variável; não são relocados pela origem de instruções. São pressupostos desta imagem, não uma prova geral de segurança ou isolamento de dados.

## Mapa e imagem

A referência é `HDSimuladoVerilog/hd_etapa6D3_encerramento.mem`. A tabela do ID 0 contém ativo=1, ID=0, início no HD=128 e tamanho=141; a quinta palavra é 0. O boot carrega o bloco HD 128–268 na RAM de instruções 0–140. A montagem preserva literalmente a referência nas regiões RAM 0–63 e 72–140; substitui apenas 64–71 pelo novo P0. Logo, preserva as entradas e tratadores de kernel em 0, 32, 40 e 41, os bytes históricos restantes em 72–127 e o P1 em 128–140. Não há sobreposição com P1 ou os tratadores. A região 72–74 contém instruções históricas de P0 que não são executadas neste teste após o HALT em 71.

`executar_8b6.py` chama a função `build` do empacotador `etapa8b/criar_imagens.py` com três segmentos: referência 0–63, novo programa 64–71 e referência 72–140. Verifica todas as palavras preservadas e os metadados. Gera `ram_8b6.mem` e `hd_8b6.mem` em cópia experimental; não altera o HD histórico.

## Testbench e simulação

Executar `python etapa8b/etapa8b6/executar_8b6.py` na raiz do compilador. O script usa diretório temporário, compila o compilador com GCC, compila `calculo.cm --profile user`, monta em 64 com `etapa8b/montar.c`, gera imagens, compila os fontes `VERILOG_FILE` do QSF atual e a bancada nova com `vlog -sv`, e executa `vsim -c -lib work tb_cminus_8b6 -do "run -all; quit -f"`. O log persistido é `modelsim_8b6.log`. A bancada não altera a CPU: carrega o binário esperado, verifica as oito palavras na RAM após boot e compara cada instrução de P0 efetivamente concluída com PC e palavra esperados. O HALT é observado separadamente, pois o sinal de instrução concluída o exclui. Um limite de 3.000.000 ciclos do clock de 50 MHz detecta travamento.

Evidência observada no log: boot concluído; PCs 64–70 executaram `47d0009b`, `7c000042`, `44000007`, `44100005`, `00300100`, `6000c000`, `4c000010`; no trap em PC 71, a palavra era HALT, `RAM_DADOS[16]=12` e `continuar_apos_encerramento=1`. Ao final, P0 e P1 estavam finalizados e o PC do kernel era 32. ModelSim terminou em 1.320.191 ns com `Errors: 0, Warnings: 0`. Isso é evidência de execução real no RTL simulado, além da comparação dos arquivos.

## Encerramento e limitações

O programa de teste tem `void main` sem `return` explícito e alcança o `halt` acrescentado ao fim do arquivo. Esse caminho foi observado e reconhecido pelo SO. Um segundo arquivo, `retorno_main.cm`, apenas examina a geração: seu `return 12` produz `loadIM t62 12`, `jumpR t63` e depois `halt` no arquivo. Não foi demonstrado que esse salto alcance o HALT ou encerre corretamente; não houve adaptação ao compilador. O RTL trata HALT de usuário e `syscall 4` como condições de encerramento, mas a execução desta prova usa HALT apenas; syscall 4 não foi testada aqui e nenhuma equivalência geral é presumida. Em kernel, HALT tem outra consequência. O resultado está em RAM de dados compartilhada e não prova isolamento entre processos.

## Testes obrigatórios

| ID | Resultado | Evidência |
|---|---|---|
| T8B6-01 | PASSOU | C- compilado com perfil user; `executar_8b6.py`. |
| T8B6-02 | PASSOU | Oito palavras e Assembly comparados a valores esperados; `main` em 66. |
| T8B6-03 | PASSOU | 64–71 dentro da faixa disponível, sem sobrepor 0–63 nem P1 128–140. |
| T8B6-04 | PASSOU | RAM e HD experimentais, tabela e demais 133 palavras comparados à referência. |
| T8B6-05 | PASSOU | Execução efetiva em ModelSim e `RAM_DADOS[16]=12`. |
| T8B6-06 | PASSOU, escopo limitado | HALT do programa testado, transição ao outro processo e estado final do SO observados; `return` explícito e `syscall 4` não foram validados em execução. |
| T8B6-07 | PASSOU | Dez exemplos: binários, Assembly e intermediários comparados byte a byte com a linha de base 8B. |
| T8B6-08 | PASSOU | Testes 8A, perfis, origem e empacotador 8B. |
| T8B6-09 | PASSOU | Testbench histórico 6D.3 sem alterações; também passou com imagem histórica reconstruída. |

Regressões executadas por `python etapa8b/etapa8b6/regressoes_8b6.py`, em cópias temporárias para preservar resultados anteriores; saída em `regressao_8b6.log`. O teste histórico não usa o programa novo; a bancada nova é a prova de execução do programa novo.

## Pendências

Permanece pendente validar retorno explícito de `main`, definir ABI e encerramento para casos gerais, suportar ou contornar adequadamente branches negativos sem presumir mudança de hardware, posicionamento/relocação geral, isolamento de memória e perfis C- BIOS/kernel. Também não se demonstrou execução física na FPGA. A prova permite continuar a integração de programas simples, mas não declara completa a Etapa 8B nem autoriza concluir a prontidão para 8C.
