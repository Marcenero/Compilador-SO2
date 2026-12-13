# Etapa 8B.7 — execução C- e fluxo de controle

## Resultado

**Parcial: a subetapa 8B.7A falhou no encerramento por `return` explícito de `main`.** `if`, `if/else`, `while`, uma chamada com parâmetro e retorno, e uma execução conjunta controlada de dois programas C- passaram em simulação. A falha de `return` não foi corrigida; os demais cenários são independentes e usam `void main` sem `return` explícito.

## Arquivos e reprodução

Todos os novos arquivos estão em `etapa8b/etapa8b7`: seis fontes `.cm`, `syscall.asm`, Assemblies e binários gerados (`*.asm` e `*.bin.txt`), as bancadas novas `tb_8b7.v` e `tb_dois.v`, scripts `gerar_casos.py`, `simular.py`, `simular_dois.py`, `regressoes.py` e logs dos cenários e regressões. O programa P0 do teste duplo é `etapa8b/etapa8b6/calculo.cm` e seu binário da 8B.6. Nenhum arquivo pré-existente de compilador ou hardware foi modificado; não se alteraram RTL, BIOS, kernel, escalonador, ISA, QSF, SDC, `.mem` históricos ou testbenches históricos. As imagens de teste são criadas em diretórios temporários.

Da raiz do projeto, execute:

```text
python etapa8b/etapa8b7/gerar_casos.py
python etapa8b/etapa8b7/simular.py retorno
python etapa8b/etapa8b7/simular.py syscall
python etapa8b/etapa8b7/simular.py if_simples
python etapa8b/etapa8b7/simular.py if_else
python etapa8b/etapa8b7/simular.py laco
python etapa8b/etapa8b7/simular.py funcao
python etapa8b/etapa8b7/simular_dois.py
python etapa8b/etapa8b7/regressoes.py
```

O script de geração compila o compilador com GCC e monta os programas em 64, exceto `segundo.cm`, montado em 128. Os scripts de simulação usam `vlib`, `vlog -sv` com os fontes atuais listados no QSF e `vsim -c` com bancada nova, temporária e limite de três milhões de ciclos do clock de 50 MHz. A bancada confere na RAM as palavras carregadas, compara cada instrução executada de P0 com seu binário e registra PC/palavra; o teste duplo faz o mesmo para P0 e P1. Logs separados registram comandos, observações e resultado. Nestas simulações o processador usa configuração 6D.3 de dois processos, contexto e Round Robin; P1 histórico permanece ativo nos testes individuais.

## 8B.7A — encerramento: FALHOU para `return` de main

`retorno.cm` contém `int main(void) { return 12; }`. Após `loadIM t61 155` e `jump main`, o gerador emite `loadIM t62 12`, `jumpR t63` e, em seguida no arquivo, `halt`. No reset o banco de registradores é zerado, e o salto inicial para `main` é `jump`, não `jal`; neste cenário, t63 permanece **0**. A simulação registrou PC 64, 65, 66 e 67; em 67 executou `83f00000` (`jumpR t63`) com t63=0, e depois alcançou **PC 0 ainda em modo usuário sem trap**. O HALT não foi alcançado. O log `retorno.log` considera **aprovada a detecção dessa falha**; não significa que o encerramento funcional passou. A bancada encerra assim que observa PC 0, portanto não reivindica o comportamento subsequente.

O cenário separado `syscall.asm` grava 12 em RAM[16] e executa `syscall 4` em PC 66; `syscall.log` confirma trap de usuário e P0 finalizado. A 8B.6 confirmou separadamente HALT de usuário, também gerando trap e finalização. O RTL `controleEncerramento.v` reconhece os dois eventos no caminho de encerramento de usuário; estes testes demonstram cada caminho pontual, não equivalência universal. `jumpR` é um salto, não uma instrução de encerramento. Em modo kernel, HALT tem outra semântica.

Alternativa futura, não implementada: um modo de compilação opt-in para o SO poderia encaminhar o `return` de `main` a um epílogo explícito de término, preservando o valor de retorno e sem mudar funções comuns ou o perfil histórico. A escolha entre HALT e syscall, interação com o kernel, formas de retorno e testes de compatibilidade ainda precisam de especificação. Não se deve alterar todos os programas automaticamente.

## 8B.7B — condicionais e laço: PASSOU nos casos testados

| Fonte | Construção | Esperado e observado | Evidência |
|---|---|---|---|
| `if_simples.cm` | `if (2 < 3)` | RAM[16]=7; HALT em 73 | `if_simples.log` |
| `if_else.cm` | `if (5 < 3) ... else ...` | RAM[16]=9; HALT em 75 | `if_else.log` |
| `laco.cm` | soma 2 três vezes | RAM[17]=6; HALT em 85 | `laco.log` |

O laço gera `blt` para a frente e, no PC 84, `jump L0` absoluto para o PC 70. O salto para trás foi observado três vezes, sem usar branch negativo. A bancada registrou 52 instruções de P0 e 16 IRQs/17 ERETs até o trap; os contadores incluem eventos do outro processo histórico. Isto comprova somente o caso testado, não que todos os laços e branches sejam compatíveis. O extensor RTL continua preenchendo zeros nos 14 bits de imediato; branch negativo permanece não suportado e não foi alterado.

## 8B.7C — função e pilha: PASSOU no caso testado

`funcao.cm` implementa `dobro(n) { return n+n; }` e atribui `dobro(6)` a uma variável local de `main`. Resultado esperado e observado: RAM[17]=12, HALT em PC 89 (`funcao.log`). O Assembly usa endereço de dados 0 para o argumento, RAM[16] para o parâmetro e RAM[17] para o resultado; `t62` leva o valor de retorno. No teste, `jal dobro` em PC 82 salta para PC 66 e grava retorno 83 em t63; `jumpR t63` em PC 76 retorna a 83. A pilha usa `t61` inicial 155, salva dados nos endereços 155 e 154, desce até 153 e volta a 155, dentro da RAM de dados 0–255. Esses acessos foram inferidos das instruções executadas e dos valores registrados de t61; a simulação verificou o resultado final, não monitorou cada célula de pilha individualmente.

A convenção observada usa áreas de argumentos e variáveis fixas na RAM de dados compartilhada, além da pilha inicial comum em 155. Este teste não prova segurança para recursão, múltiplos parâmetros, reentrância, chamadas aninhadas arbitrárias ou processos concorrentes que acessem as mesmas áreas; não foi criada uma ABI nova.

## 8B.7D — dois programas C-: PASSOU no cenário restrito

P0 é `calculo.cm` da 8B.6 em 64–71: grava 12 em RAM[16]. P1 é `segundo.cm` em 128–135: declara um local reservado em 16 sem acessá-lo e grava `8+3=11` em RAM[17]. O Assembly de ambos foi inspecionado e o script exige sequências de opcodes contendo somente um store direto em cada endereço; não há `loadI`/`storeI`, chamadas ou acesso à pilha, apesar de ambos inicializarem t61 em 155. A separação é manual e específica dos dois binários; não há proteção nem isolamento geral da RAM de dados.

A imagem usa o kernel e tratadores históricos em 0–63, com P0 e P1 substituídos somente em 64–71 e 128–135; as demais palavras históricas são preservadas. `dois.log` mostra P0 em 64–67, IRQ no PC 68, ERET para P1 em 128, IRQ no PC 132, ERET para P0 em 68, HALT de P0 em 71 com RAM[16]=12, ERET para P1 em 132 e HALT de P1 em 135 com RAM[17]=11. Foram observados 2 IRQs e 3 ERETs; ambos ficaram finalizados. Cada palavra executada foi comparada à respectiva imagem. O caso não autoriza executar dois programas C- arbitrários, que normalmente compartilham posições e pilha e podem corromper-se.

## Regressões e pendências

`regressoes.py` executou em cópias temporárias: 8B.6 completa; testes 8A e 8B; comparação byte a byte dos dez programas com a linha de base 8B; 6D.3 histórico e imagem histórica reconstruída. **Todos passaram**, conforme `regressoes.log`. Os logs individuais das novas simulações terminam com zero erros do ModelSim; o teste de retorno registra uma falha funcional esperada, não um sucesso de encerramento.

Pendências: corrigir de forma opt-in e validar o retorno de `main`; definir layout, pilhas e isolamento para concorrência arbitrária; tratar a limitação de branch negativo; ampliar cobertura de condições, funções e chamadas; definir perfis de BIOS/kernel e integração. Não houve validação física na FPGA nem início da Etapa 8C.
