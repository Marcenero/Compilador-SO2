# Testes dos programas no ModelSim

A suíte executou **132 simulações**. As 29 entradas de regressão foram executadas com cada uma das três versões. A 10F.2 também teve 42 ensaios de fronteira e três de concorrência. As 58 execuções de referência reproduziram a 10F.1, inclusive as falhas históricas esperadas. Os 74 ensaios da 10F.2 encerraram por HALT, conferiram o resultado e voltaram ao menu. [Resultados e métricas por caso](../evidencias/modelsim/resultados.json)

## Cobertura funcional da 10F.2

| Programa | Casos e resultados observados |
|---|---|
| busca | Primeiro, intermediário, último, ausente e duplicatas → 0, 4, 9, 11 e 1. [Duplicatas](../evidencias/modelsim/busca_duplicatas_10f2.log) |
| fat | 0, 1, 5, 11 e 12 → 1, 1, 120, 39.916.800 e 479.001.600. Entradas 13 e 32.767 → 65.537, sem chamadas. [12!](../evidencias/modelsim/fat_doze_10f2.log) · [13](../evidencias/modelsim/fat_treze_10f2.log) |
| fib | 0, 1, 6, 10, 12 e 16 → 0, 1, 8, 55, 144 e 987. Entradas 17 e 32.767 → 65.537, sem chamadas. [Limite válido](../evidencias/modelsim/fib_dezesseis_10f2.log) |
| gcd | (48,18), (17,0), (0,17), (1024,1024), (17711,28657), (32767,32766) e (0,0) → 6, 17, 17, 1.024, 1, 1 e 0. Nenhuma divisão por zero. (17,0) e (0,0) fizeram zero divisões. [Dois zeros](../evidencias/modelsim/gcd_dois_zeros_10f2.log) |
| minmax | Vetor misto → 0 e 9. Repetidos com extremos → 0 e 32.767. Todos iguais a 7 → 7 e 7. Todos zero → 0 e 0. [Repetidos altos](../evidencias/modelsim/minmax_repetidos_altos_10f2.log) |
| pascal | 1, 5 e 10 linhas → 1, 15 e 55 coeficientes corretos. Entradas 0, 11, 12 e 32.767 → uma sentinela, sem chamadas e sem acesso vetorial. [Dez linhas](../evidencias/modelsim/pascal_dez_10f2.log) · [Onze linhas](../evidencias/modelsim/pascal_onze_10f2.log) |
| potencia | 2⁵ → 32, 2⁰ e 0⁰ → 1, 0³²⁷⁶⁷ → 0 e 1³²⁷⁶⁷ → 1. 32.767¹ e 32.767² → 32.767 e 1.073.676.289. 2³¹ → 2.147.483.648 e 1.625³ → 4.291.015.625. 2³², 1.626³, 32.767³ e 2³²⁷⁶⁷ → 65.537. [Cubo válido](../evidencias/modelsim/potencia_quase_limite_10f2.log) · [Cubo rejeitado](../evidencias/modelsim/potencia_cubo_excede_10f2.log) |
| primos | 0, 1, 2, 10, 25, 97 e 128 → 0, 0, 1, 4, 9, 25 e 31. Entradas 129 e 32.767 → 65.537, sem chamadas. [128](../evidencias/modelsim/primos_cento_vinte_oito_10f2.log) |
| somaAte | 0, 1, 10, 500 e 32.767 → 0, 1, 55, 125.250 e 536.854.528. O caso máximo mostrou aviso de faixa e preservou a palavra no buffer. [32.767](../evidencias/modelsim/somaAte_switch_max_10f2.log) |
| sort | Vetor misto, crescente, decrescente, com duplicatas, todos iguais e com valores próximos de 32.767. As seis sequências coincidiram com a ordenação de referência elemento por elemento. [Extremos](../evidencias/modelsim/sort_switch_max_10f2.log) |

## Custo e fronteiras

| Caso | Instruções | Ciclos | Chamadas totais | Profundidade | Piso da pilha | Resultados |
|---|---:|---:|---:|---:|---:|---:|
| fat(12) | 348 | 456 | 12 | 12 | 131 | 1 |
| fib(12) | 18.368 | 23.736 | 465 | 12 | 109 | 1 |
| fib(16) | 126.124 | 162.864 | 3.193 | 16 | 93 | 1 |
| gcd(17711,28657) | 943 | 1.302 | 23 | 23 | 87 | 1 |
| pascal(10) | 2.479 | 3.254 | 1 | 1 | 154 | 55 |
| potencia(1625,3) | 139 | 244 | 1 | 1 | 152 | 1 |
| primos(128) | 33.096 | 43.904 | 127 | 1 | 152 | 1 |
| somaAte(32767) | 458.779 | 622.646 | 1 | 1 | 153 | 1 |

Os ciclos abrangem a execução da rodada até o vetor final, com a espera de entrada acelerada pela bancada. A 1 MHz, fib(16), primos(128) e somaAte(32.767) ocuparam aproximadamente 163 ms, 44 ms e 623 ms nesse intervalo. A prova de soma usou orçamento de 800.000 instruções e 1.450.000 ciclos. O caminho de primalidade em 128 fez 1.827 REMs. Os vetores exercitados ficaram em 16–25. O menor endereço de pilha observado foi 87, no GCD.

## Concorrência e retorno ao menu

| Cenário | Quantum | Buffers P0 e P1 | IRQs | Cargas de código | Instruções | Ciclos |
|---|---:|---|---:|---:|---:|---:|
| Fibonacci(10) e GCD(48,18) | 512 | 55 e 6 | 1 | 3 | 7.156 | 10.181 |
| Mesmo ID de somaAte, 500 e 10 | 4 | 125.250 e 55 | 91 | 1 | 7.222 | 28.564 |
| Fibonacci(10) e fatorial inválido com 13 | 4 | 55 e 65.537 | 9 | 11 | 7.009 | 13.855 |

Em cada rodada concorrente, ambos os processos terminaram. O monitor conferiu o ID ativo, o RA em cada chamada, os acessos de pilha e os buffers por PID. No caso inválido, fatorial emitiu a sentinela e encerrou sem chamada recursiva. O shell apresentou P0 antes de P1, confirmou a fase final e atingiu o IN do menu no PC 163. O monitor fez a mesma conferência de apresentação e retorno em todos os ensaios da 10F.2. Para cada resultado, comparou a palavra no buffer ao OUT do kernel, conferiu PID, ID, índice, contagem e os segmentos dos displays ou o aviso `FORA DOS 8 DIG.`. [IDs distintos](../evidencias/modelsim/concorrente_distintos_10f2.log) · [Mesmo ID](../evidencias/modelsim/concorrente_mesmo_id_10f2.log) · [Inválido e válido](../evidencias/modelsim/concorrente_invalido_10f2.log)

## Reprodução

Execute na raiz do compilador com Python 3.12, GCC e ModelSim 19.1.

```powershell
python -B etapa10f/10f2/testes/recompilar_10f2.py
python -B etapa10f/10f2/testes/simular_10f2.py --jobs 4
```

A recompilação usa diretórios isolados. A simulação usa o empacotador da 10C e uma cópia temporária da 10E fora do OneDrive. Há uma imagem completa por versão, com os IDs 1–10 e o kernel aprovado no ID 0. As imagens ficam na cópia temporária e os manifestos, logs e métricas ficam em `evidencias/`. Use `--filtro` e `--saida` para executar um subconjunto em outro destino. [Scripts](../testes/) · [Bancada](../testes/tb_programa10f2.v) · [Logs e manifestos](../evidencias/modelsim/)
