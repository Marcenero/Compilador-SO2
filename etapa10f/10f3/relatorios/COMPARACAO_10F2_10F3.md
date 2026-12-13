# Comparação entre 10F.2 e 10F.3

Os dez fontes têm o mesmo SHA-256 da versão aprovada. Todos foram recompilados com `--profile user-so` e começam com PC lógico 0 e SP lógico 255. Os dez binários anteriores começavam com SP 155 e terminavam por HALT. Os novos terminam por SYSCALL 4. O inventário registra SHA-256 do fonte, Assembly e binário novos, SHA-256 do binário anterior, mapa de operandos diretos, alvos de salto e reservas de cada prólogo e ponto de chamada. O Assembly anota os símbolos e seus endereços. [Inventário](../evidencias/compilacao/inventario.json) · [Assembly](../assembly/) · [Binários](../binarios/)

## Código, dados e pilha

A seta indica 10F.2 → 10F.3. O intervalo estático na 10F.3 inclui os argumentos em 0–15. Busca, minmax, Pascal e sort têm um vetor em 16–25. O prólogo de `main` reserva zero palavras em todos os dez executáveis. As demais funções reservam uma palavra para RA por ativação. A coluna de salvamento registra as reservas por chamada que aparecem em cada executável, em palavras. [Organização da ABI](ABI_DEFINITIVA.md)

| Programa | Código em palavras | Dados estáticos 10F.3 | Salvamento por chamada | Pico de pilha | Profundidade máxima |
|---|---:|---:|---:|---:|---:|
| busca | 89 → 106 | 0–32 | 3 | 4 → 4 | 1 → 1 |
| fat | 71 → 92 | 0–18 | 1 ou 2 | 25 → 25 | 12 → 12 |
| fib | 111 → 136 | 0–20 | 2 ou 3 | 63 → 63 | 16 → 16 |
| gcd | 74 → 95 | 0–19 | 2 | 69 → 69 | 23 → 23 |
| minmax | 91 → 105 | 0–31 | 1 | 2 → 2 | 1 → 1 |
| pascal | 129 → 143 | 0–29 | 1 | 2 → 2 | 1 → 1 |
| potencia | 115 → 132 | 0–23 | 3 | 4 → 4 | 1 → 1 |
| primos | 102 → 119 | 0–20 | 3 | 4 → 4 | 1 → 1 |
| somaAte | 53 → 70 | 0–20 | 2 | 3 → 3 | 1 → 1 |
| sort | 194 → 219 | 0–38 | 1 ou 6 | 9 → 9 | 2 → 2 |

A medida de pilha vai do SP inicial até a posição mais baixa reservada ou acessada, incluindo essa posição. Os picos e a profundidade da tabela vêm dos casos individuais. Fatorial preserva o parâmetro escalar na recursão e mantém o pico de 25 palavras com entrada 12. GCD mantém o maior pico, 69 palavras, com piso 187 na 10F.3. Sort mantém o maior executável, que usa 219 de 1.024 palavras. A capacidade por PID continua em 256 palavras de dados e 64 de buffer.

## Trabalho executado

As somas por programa usam as rodadas individuais pareadas. A contagem de instruções cobre conclusões em modo usuário segundo o mesmo critério das duas bancadas. Os ciclos incluem a espera por entrada e as trocas de contexto durante a rodada, até a entrada no vetor 32. O tempo de apresentação pelo menu é conferido separadamente.

| Programa | Casos | Instruções executadas | Ciclos | Resultados na 10F.2 e na 10F.3 |
|---|---:|---:|---:|---:|
| busca | 5 | 1.453 → 1.498 | 3.266 → 3.311 | 5 |
| fat | 7 | 934 → 1.181 | 1.308 → 1.555 | 7 |
| fib | 8 | 152.586 → 183.490 | 197.166 → 228.070 | 8 |
| gcd | 7 | 1.476 → 1.771 | 2.364 → 2.659 | 7 |
| minmax | 4 | 1.648 → 1.684 | 3.262 → 3.298 | 8 |
| pascal | 7 | 3.573 → 3.604 | 4.767 → 4.798 | 75 |
| potencia | 13 | 2.998 → 3.115 | 4.837 → 4.954 | 13 |
| primos | 9 | 57.864 → 59.929 | 76.817 → 78.882 | 9 |
| somaAte | 5 | 466.097 → 466.142 | 632.647 → 632.692 | 5 |
| sort | 6 | 12.660 → 13.146 | 19.074 → 19.560 | 60 |

Nas 74 rodadas pareadas, incluindo as três concorrentes, as duas versões produziram 203 resultados. As instruções passaram de 722.676 para 759.833 (+5,14%) e os ciclos de 998.108 para 1.036.913 (+3,89%). A nova campanha completa apresentou 769 resultados em 79 rodadas. Em dez instâncias simultâneas, cada Pascal produziu 55 palavras, abaixo do limite de 64 por PID. [Impacto por caso](../evidencias/modelsim/impacto_10f2_10f3.json) · [Campanha completa](../evidencias/modelsim/resultados.json)
