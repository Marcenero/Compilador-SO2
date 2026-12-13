# Resultados das sondas do compilador

| Bloco | ModelSim | Compilação e montagem |
|---|---:|---:|
| 10F.3A | 5/5 | 29/29 |
| 10F.3B | 6/6 | 4/4 |
| 10F.3C | 20/20 | 8/8 |
| Total | 31/31 | 41/41 |

Dos 41 testes da CLI e do montador, 40 exigem diagnóstico e status diferente de zero. O caso positivo confirma que 1.024 palavras são aceitas. Os testes de falha preparam um arquivo binário de uma execução anterior ou bloqueiam uma saída com um diretório e conferem que nenhum binário é publicado. Os resultados individuais registram o status e os logs registram os diagnósticos. [10F.3A](../evidencias/bloco_a/resultados.json) · [10F.3B](../evidencias/bloco_b/resultados.json) · [10F.3C](../evidencias/bloco_c/resultados.json)

## Literais e relações

| Decimal solicitado | Palavra no buffer |
|---:|---:|
| 0 | `00000000` |
| 1 | `00000001` |
| 16.383 | `00003fff` |
| 16.384 | `00004000` |
| 32.767 | `00007fff` |
| 65.537 | `00010001` |
| 99.999.999 | `05f5e0ff` |
| 2.147.483.647 | `7fffffff` |
| 2.147.483.648 | `80000000` |
| 4.294.967.295 | `ffffffff` |

Os valores foram lidos da RAM de buffers do ModelSim e mantiveram a ordem. A partir de 100.000.000, o shell indica que o valor excede oito dígitos. A bancada legada de A/B amostra a ULA na conclusão, depois da escrita de registrador. Em `MULTI t0 t0 8192`, essa leitura pode calcular o produto de diagnóstico novamente com o destino já atualizado. Os avisos `ALU_OVER` dessas sondas de literal não fazem parte do critério de aprovação. O Assembly recompõe prefixos em base 8.192, cada um limitado pelo próprio literal, e os buffers confirmam o resultado. [Log de literais](../evidencias/bloco_a/sim_literais.log) · [Assembly](../evidencias/bloco_a/literais.asm)

A sonda de relações cobre as seis operações em condição, atribuição, argumento e retorno. Em cada contexto a máscara é 41 para operandos iguais, 14 para menor e 50 para maior. Os pares com 2.147.483.648 exercitam comparação sem sinal. A sonda original de atribuição produz 1. [Matriz de relações](../evidencias/bloco_a/sim_relacoes_contextos.log) · [Sonda original](../evidencias/bloco_a/sim_relacional_valor.log)

## Dez configurações da 10F.1

| Configuração | Resultado observado na 10F.3 |
|---|---|
| `retorno_padrao` | Buffer 21, r62 = 7, HALT e menu. |
| `retorno_so` | Buffer 21, r62 = 7, SYSCALL 4 e menu. |
| `queda_so` | Buffer 22, SYSCALL 4 e menu. |
| `aninhada` | `par(4,id(9))` produz 50. |
| `fib_expressao` | Fibonacci com duas chamadas na mesma expressão produz 8 para entrada 6. |
| `literal_16384` | Buffer 16.384. |
| `relacional_valor` | Atribuição produz 1. |
| `slot_p0` | SP 95, buffer 21, SYSCALL 4. |
| `slot_p1` | SP 191, buffer 21, SYSCALL 4. |
| `sem_sinal` | Divisão, resto e comparação produzem 2.147.483.647, 1 e 1. |

As dez configurações correspondem a sete fontes. O bloco C as executou novamente com menu e registradores conferidos. O bloco B também testa efeitos de avaliações aninhadas sobre globais, ordem dos argumentos, vetores passados entre ativações recursivas, escopos homônimos e preservação do IN quando o retorno é descartado. [Resultados de C](../evidencias/bloco_c/resultados.json) · [Resultados de B](../evidencias/bloco_b/resultados.json)

No perfil `user-so`, retorno explícito, retornos antecipados e queda usam o mesmo epílogo de `main`. A bancada confere SP 255 na entrada e nos encerramentos normais. A recursão cabe até a fronteira indicada pela sonda e é encerrada de forma controlada quando a próxima reserva ultrapassaria o limite. [Guarda e logs de fronteira](GUARDA_PILHA.md)
