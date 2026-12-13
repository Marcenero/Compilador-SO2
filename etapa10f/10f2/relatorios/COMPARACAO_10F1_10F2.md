# Comparação entre 10F.1 e 10F.2

Foram reexecutados os mesmos 29 casos com os executáveis históricos, com os recompilados da 10F.1 e com os novos da 10F.2. Nas duas versões de referência, a verificação exige mesmos motivos de término, valores de buffer, ciclos, instruções, profundidade e acessos registrados pela 10F.1. Essas execuções reproduzem também as divergências históricas e as interrupções esperadas. Na 10F.2, a verificação exige o contrato novo, ausência de overflow e underflow observados e retorno ao menu.

| Programa | Histórico → 10F.1 → 10F.2, palavras | Diferença funcional nas entradas comparadas |
|---|---:|---|
| busca | 89 → 89 → 89 | O histórico devolve 11 para o alvo no índice 4. A 10F.1 corrige para 4 e a 10F.2 preserva o binário. |
| fat | 58 → 58 → 71 | Histórico e 10F.1 colidem com dados estáticos para zero e publicam valor truncado para 13. Na 10F.2, zero devolve 1 e 13 publica 65.537 antes de chamar a recursão. |
| fib | 70 → 98 → 111 | Histórico devolve 3 e 5 para 6 e 10. A 10F.1 devolve 8 e 55. A 10F.2 preserva esses valores e limita a entrada a 16. |
| gcd | 74 → 74 → 74 | Mesmas palavras e mesmos valores nos três casos de regressão. |
| minmax | 91 → 91 → 91 | Mesmas palavras e o mesmo par mínimo, máximo. |
| pascal | 103 → 103 → 129 | Histórico e 10F.1 tentam ler o endereço 26 na 11ª linha. A 10F.2 sinaliza erro antes de acessar o vetor e mantém os 15 e 55 resultados válidos de cinco e dez linhas. |
| potencia | 66 → 66 → 115 | Histórico e 10F.1 publicam 1.073.840.127 para 32.767³ após overflow. A 10F.2 publica 65.537 sem executar o produto inválido. |
| primos | 133 → 89 → 102 | Histórico excede o orçamento com 10 e 97. A 10F.1 passa com 4 e 25 via REM. A 10F.2 mantém REM e limita a entrada a 128. |
| somaAte | 53 → 53 → 53 | Mesmas palavras e mesmos valores. A 10F.2 também mediu a entrada máxima do painel. |
| sort | 194 → 194 → 194 | Mesmas palavras, ordem crescente e multiplicidades preservadas. |

O inventário registra hashes dos fontes de trabalho, dos fontes da 10F.1, dos três conjuntos de binários, do Assembly e do intermediário. Os cinco fontes sem alterações reproduzem o binário da 10F.1 palavra por palavra. Os dez compilam com as mesmas unidades C do compilador, perfil padrão e SP 155. O verificador independente conferiu campos, alvos e a codificação de cada palavra. [Inventário de recompilação](../evidencias/compilacao/inventario.json) · [Resultados comparativos por caso](../evidencias/modelsim/resultados.json)

Os manifestos preservam o kernel de 234 palavras, o formato do catálogo e o ID de cada programa. O repacotamento posiciona os payloads pelo tamanho de cada binário. [Histórico](../evidencias/modelsim/hd_historico.json) · [10F.1](../evidencias/modelsim/hd_10f1.json) · [10F.2](../evidencias/modelsim/hd_10f2.json)
