# Resultados dos programas no ModelSim

Foram executadas 69 simulações completas do procedimento de ensaio: 29 entradas com o binário histórico, 29 com o novo, dez sondas do compilador e um ensaio de dois PIDs no mesmo ID. São 26 casos solicitados por versão e três fronteiras numéricas adicionais. Entre os 26 solicitados, 19 históricos e 24 novos chegaram ao encerramento com o resultado esperado. Os demais expuseram as divergências ou limites monitorados abaixo.

## Casos pedidos

O vetor misto foi `[9,3,7,1,8,2,6,5,4,0]`. Para duplicatas, usou-se `[7,2,7,4,2,8,4,0,8,2]`. As sequências de resultados estão na ordem das entradas desta tabela.

| Programa | Entradas | Esperado | Histórico | Novo |
|---|---|---|---|---|
| busca | Alvos 9, 8 e 11 no vetor misto | Índices 0, 4 e sentinela 11 | 0, **11**, 11 | 0, 4, 11 |
| fat | 0, 1, 5 | 1, 1, 120 | Colisão de pilha, 1, 120 | Colisão de pilha, 1, 120 |
| fib | 0, 1, 6, 10 | 0, 1, 8, 55 | 0, 1, **3**, **5** | 0, 1, 8, 55 |
| gcd | (48,18), (17,0), (17711,28657) | 6, 17, 1 | 6, 17, 1 | 6, 17, 1 |
| minmax | Vetor misto | 0 e 9 | 0 e 9 | 0 e 9 |
| pascal | 5, 10 e 11 linhas | 15 e 55 coeficientes de referência. Para 11, ensaio monitorado do limite. | 15 e 55 corretos. Com 11, 55 válidos antes de LOADI fora do vetor. | Mesmo resultado |
| potencia | (2,5), (2,0) | 32, 1 | 32, 1 | 32, 1 |
| primos | Limites 2, 10 e 97 | 1, 4, 25 | 1, orçamento esgotado, orçamento esgotado | 1, 4, 25 |
| somaAte | 10 e 500 | 55, 125.250 | 55, 125.250 | 55, 125.250 |
| sort | Vetor misto e duplicatas | 0–9 e `[0,2,2,2,4,4,7,7,8,8]` | Ambos corretos | Ambos corretos |

## Fronteiras e sondas adicionais

| Caso | Evidência |
|---|---|
| fat(12) | Ambas as versões gravaram 479.001.600 no buffer, acima do limite dos displays. [Log](../evidencias/modelsim_programas/fat_doze_novo.log) |
| fat(13) | Produto exato 6.227.020.800, uma multiplicação excedeu 32 bits e o buffer guardou 1.932.053.504 em ambas as versões. [Log](../evidencias/modelsim_programas/fat_treze_novo.log) |
| potencia(32767,3) | Produto exato 35.181.150.961.663. Ambas gravaram 1.073.840.127, o valor módulo 2³². [Log](../evidencias/modelsim_programas/potencia_overflow_novo.log) |
| Retorno de main, padrão | Publicou 21, fez JUMPR com alvo 0 e reiniciou. O monitor encerrou ao observar PC 0 novamente. [Log](../evidencias/modelsim_programas/retorno_padrao.log) |
| Retorno e queda de main, `--so-exit` | Opcode 38 com imediato 4, vetor final PC 32 e saídas 21 e 22. O retorno explícito preservou 7 em r62. [Retorno](../evidencias/modelsim_programas/retorno_so.log) · [Queda](../evidencias/modelsim_programas/queda_so.log) |
| Aninhamento de argumentos | `id(n)` devolve `n+1`. Em `par(4,id(9))`, a chamada interna recebeu o primeiro slot com 4 e a externa recebeu 5 e 9. Saiu 59 quando deveria sair 50. [Log](../evidencias/modelsim_programas/aninhada.log) |
| Fibonacci com chamadas em uma expressão | Entrada 6, saída 3 em vez de 8. Confirma a falha de temporário vivo mesmo com o compilador atual. [Log](../evidencias/modelsim_programas/fib_expressao.log) |
| Literal de 14 bits mais um | 16.384 passou pelo frontend e foi mascarado para zero na montagem de LOADIM. [Log](../evidencias/modelsim_programas/literal_16384.log) |
| Relação usada como valor | `2 < 3` em atribuição deveria publicar 1. O IR emitiu operação desconhecida e a saída foi zero. [Log](../evidencias/modelsim_programas/relacional_valor.log) |
| Operações sem sinal | `0 - 1` produziu 4.294.967.295. O RTL gravou 2.147.483.647 para divisão por 2, 1 para o resto e 1 para indicar maior que zero. [Log](../evidencias/modelsim_programas/sem_sinal.log) |
| Slots p0 e p1 | O monitor confirmou SP 95 e 191 e ambos terminaram por SYSCALL 4 com buffer 21. As sondas são programas sem vetor e rodaram separadamente como PID 0. [P0](../evidencias/modelsim_programas/slot_p0.log) · [P1](../evidencias/modelsim_programas/slot_p1.log) |
| Dois PIDs no mesmo ID | O shell selecionou o mesmo ID de somaAte para P0 e P1. Com quantum 4 houve 91 IRQs, uma carga de código e duas saídas independentes, 125.250 e 55. P1 terminou primeiro e o último término atingiu PC 32. [Log](../evidencias/modelsim_programas/somaAte_dois_pids_novo.log) |

## Monitor e reprodução

A bancada usa o topo interativo da 10E e dirige o kernel aprovado por switches e botão. Cada nova imagem tem as mesmas 234 palavras de kernel e preserva o ID de catálogo do programa comparado. Nos ensaios individuais, o quantum é 512. O teste com dois PIDs usa a parametrização de bancada com quantum 4 para provocar preempções. A memória nominal da 10E permanece como referência. [Empacotamento e executor](../testes/simular.py) · [Bancada](../testes/tb_programa10f1.v)

A leitura vem diretamente da RAM física dos buffers e de seus metadados. O monitor registra PC, instruções completadas, ciclos, chamadas, profundidade, menor endereço de pilha acessado, conjuntos de dados diretos e vetoriais, primeira violação e totais de operações aritméticas monitoradas. ADD e MULT são verificados com resultado de 64 bits e SUB com comparação sem sinal dos operandos. Os acessos de pilha são identificados pelo uso de r61 como base. Foram usados limites de instruções, ciclos e tempo simulado. O monitor interrompeu os casos de colisão e de índice inválido no primeiro acesso detectado. Em primos histórico, registrou o underflow e parou no orçamento de 12.000 instruções. Nenhuma dessas divergências foi causada por opcode indisponível ou endereço fora do bloco de usuário.

No caso fat(0), a profundidade chegou a 68 chamadas, o menor endereço de pilha válido observado foi 19 e a tentativa seguinte atingiu 18 no PC 20. Pascal(11) atingiu o PC 41, endereço 26, após 55 saídas válidas. GCD(17711,28657) chegou a 23 chamadas e piso lógico 87. Fibonacci(10) novo teve 177 chamadas, com profundidade máxima 10 e piso 117. Os logs registram o resultado do encerramento e a checagem da pilha restaurada. [Resultados completos e limites por caso](../evidencias/modelsim_programas/resultados.json)

Da raiz do compilador, execute `python -B etapa10f/10f1/testes/simular.py` após recompilar. Use `--filtro` para selecionar casos e `--saida` para escrever uma execução independente. O script prepara uma cópia fora do OneDrive, guarda as imagens experimentais na cópia e arquiva manifestos e logs no compilador. Cada manifesto identifica o SHA-256 da imagem reproduzível, o kernel, o conteúdo do payload e o SHA-256 do binário usado. [Manifestos e logs](../evidencias/modelsim_programas/)
