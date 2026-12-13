# Etapa 10F.1 — Auditoria e recompilação

A 10F.1 concluiu a auditoria, recompilou os dez programas com o compilador atual e comparou executáveis históricos e novos no ModelSim sobre a 10E. A bancada executou 69 simulações com o kernel experimental aprovado. Sete binários foram reproduzidos palavra por palavra. Busca, Fibonacci e primos passaram nos casos pedidos com a recompilação. Fatorial com zero e Pascal com 11 continuam fora do comportamento esperado e foram interrompidos pelo monitor. As sondas isolaram defeitos do compilador atual e confirmaram a saída por SYSCALL 4.

## Resultado por programa

| Programa | Compilou | Testes e resultados novos | Histórico e causa | Correção mínima recomendada | Mudança de hardware necessária |
|---|---|---|---|---|---|
| busca | Sim | Primeiro, outro e ausente → 0, 4, 11 | Binário antigo passa 1; o novo passa 10. Causa da discrepância no programa comprovada pelo argumento; origem do build histórico indeterminada. | Publicar a recompilação e manter a regressão de alvo fora da primeira posição. | Não |
| fat | Sim | 0 colidiu; 1 → 1; 5 → 120; 12 → 479.001.600; 13 sofreu overflow. | Persiste. Caso-base zero ausente no fonte e ausência de guarda de pilha. Limite numérico em 13!. | Tratar 0 no fonte, delimitar o domínio e adotar guarda de pilha. Distinguir 12! integral no buffer da faixa física. | Não |
| fib | Sim | 0, 1, 6, 10 → 0, 1, 8, 55 | Binário antigo sobrescreve t4. O fonte atual preserva o resultado em local. A sonda continua falhando quando deixa o temporário vivo em registrador. | Manter locais no fonte e preservar temporários vivos no backend. Delimitar custo e domínio de entrada. | Não |
| gcd | Sim | (48,18), (17,0), (17711,28657) → 6, 17, 1 | Binário reproduzido e nenhum erro nesses casos. | Preservar a regressão do segundo argumento zero e do pior par testado. | Não |
| minmax | Sim | Dez elementos → 0, 9 | Binário reproduzido e nenhum erro nesse caso. | Manter vetor de dez posições e contrato de leitura. | Não |
| pascal | Sim | 5/10 linhas → 15/55 valores. 11 → tentativa de ler posição 26 após 55 valores. | Persiste. Domínio do fonte permite extrapolar o vetor fixo e o endereço ainda é válido no bloco privado. | Validar o limite de dez linhas antes do laço. | Não |
| potencia | Sim | (2,5) e (2,0) → 32, 1; 32767³ teve overflow. | Binário reproduzido. Limite aritmético de 32 bits. | Definir domínio ou conferir cada multiplicação antes do overflow. | Não |
| primos | Sim | 2, 10, 97 → 1, 4, 25 | Auxiliar antigo entra em laço com underflow. Novo fonte e compilador usam REM e encerram. | Publicar a recompilação e manter o caminho de REM. Fixar domínio com tempo aceitável. | Não |
| somaAte | Sim | 10 e 500 → 55 e 125.250. Dois PIDs pelo mesmo ID produziram as duas saídas independentes. | Binário reproduzido e nenhum erro nos casos. | Preservar regressão de isolamento por PID. | Não |
| sort | Sim | Mistura e duplicatas ordenadas com multiplicidade correta. | Binário reproduzido e nenhum erro nesses casos. | Manter regressão de repasse de vetor e duplicatas. | Não |

## Continuidade proposta

| Etapa | Alterações recomendadas |
|---|---|
| 10F.2 | Tratar casos-base e domínios nos fontes de trabalho, começando por fatorial e Pascal. Fixar domínios numéricos e de tempo para programas como potência, Fibonacci e primos. Testar fronteiras e manter a comparação histórica. |
| 10F.3 | Implementar perfil de usuário do SO com SP lógico 255, guarda de pilha, epílogo central e validação de campos e tamanho. Corrigir preservação de temporários e separação dos argumentos aninhados. Materializar relações como valor ou rejeitá-las com diagnóstico; corrigir a emissão de literais largos, retornos e propagação de falhas. Recompilar e integrar os dez programas sob a ABI proposta. |
| 10F.4 | Implementar e ligar o kernel C- à 10E com os vetores fixos, intrínsecos mínimos e sessão persistente. Reexecutar a integração completa de boot, configuração, preempção, I/O, buffers e rodadas sucessivas. |

O compilador e os históricos serviram de referência para esta etapa, com novos artefatos isolados. Nenhuma mudança de hardware foi necessária para explicar ou contornar os problemas encontrados. As recomendações mantêm a revisão 10E como referência de integração. A redução do HD segue como otimização posterior.

[Preparação 10E](BASE_10E.md) · [Auditoria do compilador](AUDITORIA_COMPILADOR.md) · [ISA e ABI](COMPATIBILIDADE_ISA_ABI.md) · [Comparação binária](COMPARACAO_BINARIOS.md) · [Recompilação](RESULTADOS_RECOMPILACAO.md) · [Testes de programas](RESULTADOS_TESTES_PROGRAMAS.md) · [Planejamento do kernel C-](PLANEJAMENTO_KERNEL_C.md)
