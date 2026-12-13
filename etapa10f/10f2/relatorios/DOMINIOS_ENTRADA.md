# Domínios de entrada da 10F.2

Os switches entregam inteiros sem sinal de 0 a 32.767. Cada executável usa PC lógico 0 e SP lógico 155, com 256 palavras privadas por PID. Os limites abaixo foram escolhidos para os fontes desta etapa e verificados nos binários recompilados.

| Programa | Entrada válida | Resultado |
|---|---|---|
| busca | Dez valores de 0–32.767, seguidos pelo alvo na mesma faixa | Primeiro índice encontrado, de 0 a 9, ou 11 para ausência. |
| fat | n de 0 a 12 | n!, incluindo 0! = 1. Acima de 12, publica 65.537. |
| fib | n de 0 a 16 | F(0) = 0, F(1) = 1. O limite controla a quantidade de chamadas recursivas na demonstração. Acima de 16, publica 65.537. |
| gcd | Dois valores de 0–32.767 | MDC. Quando um é zero, retorna o outro. Por convenção, MDC(0,0) = 0. |
| minmax | Dez valores de 0–32.767 | Duas saídas, primeiro o mínimo e depois o máximo. |
| pascal | Uma a dez linhas | Coeficientes em ordem de linha, até 55 saídas. Zero e entradas acima de dez publicam 65.537. |
| potencia | Base e expoente de 0–32.767 cujo resultado cabe na palavra sem sinal de 32 bits | Define 0⁰ = 1. Para expoente zero, retorna 1. Zero com expoente positivo retorna 0 e base um retorna 1. Se houver overflow em qualquer multiplicação necessária, publica 65.537. |
| primos | Limite inclusivo de 0 a 128 | Quantidade de primos até o limite. Zero e um retornam 0. Acima de 128, publica 65.537. |
| somaAte | n de 0 a 32.767 | Soma de 1 até n. O resultado máximo é 536.854.528. |
| sort | Dez valores de 0–32.767 | Dez saídas em ordem crescente, com todas as ocorrências preservadas. |

## Indicação de entrada rejeitada

O programa que rejeita a entrada publica uma única palavra **65.537** e encerra por HALT. A 10E apresenta a palavra normalmente como **00065537** e identifica PID e ID no LCD. O operador confirma o resultado e segue até o menu. Optou-se pelo encerramento porque uma tentativa adicional de INPUT esperaria um novo clique e impediria o fim da rodada se o operador não respondesse.

A expressão C- `8192 * 8 + 1` usa apenas literais aceitos pelo campo de 14 bits. 65.537 excede todos os resultados de busca, GCD, minmax, sort, Pascal, primos e Fibonacci nesses domínios. Está entre 8! e 9! e entre as somas até 361 e 362. Em potência com expoente 0 ou 1, os resultados são até 32.767. Com expoente maior e base maior que 1, o resultado válido é composto, enquanto 65.537 é primo. Zero continua livre para resultados legítimos e a sentinela 11 de busca representa apenas ausência.

A palavra preserva inteiros sem sinal até 4.294.967.295. Os displays mostram até 99.999.999. Para valores válidos maiores, o LCD mostra `FORA DOS 8 DIG.`, o display apaga e o buffer conserva a palavra. Isso foi conferido com 12!, potência e soma até 32.767.

Para os programas que usam toda a faixa do painel, a entrada já está limitada pelo hardware. Os vetores têm dez elementos e os laços consomem sempre a quantidade prevista. O buffer comporta 64 palavras. Pascal é o maior produtor, com 55. Para potência com base ≥ 2, um resultado de 32 bits permite até 31 multiplicações bem-sucedidas. O próximo teste de limite encerra o laço. Bases 0 e 1 retornam em tempo constante, mesmo com expoente 32.767.
