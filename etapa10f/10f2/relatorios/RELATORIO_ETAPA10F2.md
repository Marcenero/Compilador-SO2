# Etapa 10F.2 — Correções e domínios dos programas C-

Os dez programas foram recompilados com SP 155. A campanha executou 132 simulações. As 58 simulações com os binários históricos e da 10F.1 reproduziram as evidências anteriores. As 74 da 10F.2 passaram, incluindo rejeições controladas, fronteiras de 32 bits e três rodadas concorrentes com preempção. Todas as rodadas da 10F.2 publicaram os resultados esperados e retornaram ao menu.

## Resumo por programa

As quantidades de teste e os máximos de pilha abaixo referem-se aos ensaios individuais da 10F.2. O consumo é dado em palavras de pilha acessadas e profundidade máxima de chamadas simultâneas.

| Programa | Alteração | Domínio válido | Entrada rejeitada | Testes aprovados | Instruções | Pilha máxima | Limitação restante |
|---|---|---|---|---:|---:|---|---|
| busca | Fonte preservado | Dez elementos e alvo até 32.767 | Todos os valores físicos aceitos | 5/5 | 89 | 4 palavras, profundidade 1 | Comprimento fixo 10. Devolve o primeiro índice ou 11. |
| fat | Base zero e guarda | 0–12 | 65.537 antes da recursão | 7/7 | 71 | 25 palavras, profundidade 12 | 12! cabe no buffer e excede oito dígitos. |
| fib | Guarda antes da função | 0–16 | 65.537 antes da recursão | 8/8 | 111 | 63 palavras, profundidade 16 | Custo exponencial. A demonstração conserva a recursão. |
| gcd | Fonte preservado | Dois valores até 32.767 | Todos os valores físicos aceitos | 7/7 | 74 | 69 palavras, profundidade 23 | Convenção MDC(0,0) = 0. |
| minmax | Fonte preservado | Dez elementos até 32.767 | Todos os valores físicos aceitos | 4/4 | 91 | 2 palavras, profundidade 1 | Vetor fixo. Saída mínima seguida da máxima. |
| pascal | Guarda antes do laço | 1–10 linhas | 65.537 antes de acessar o vetor | 7/7 | 129 | 2 palavras, profundidade 1 | Vetor de dez palavras. Máximo de 55 saídas por PID. |
| potencia | Bases especiais e guarda prévia de overflow | Base e expoente até 32.767, com resultado até 4.294.967.295 | 65.537 antes do produto inválido | 13/13 | 115 | 4 palavras, profundidade 1 | Valores válidos acima de oito dígitos são consultáveis no buffer. |
| primos | Guarda do custo | 0–128, inclusivo | 65.537 antes do laço | 9/9 | 102 | 4 palavras, profundidade 1 | Divisão por tentativa com REM. |
| somaAte | Fonte preservado | 0–32.767 | Todos os valores físicos aceitos | 5/5 | 53 | 3 palavras, profundidade 1 | Custo linear. A entrada máxima ocupou 622.646 ciclos e o resultado excedeu oito dígitos. |
| sort | Fonte preservado | Dez elementos até 32.767 | Todos os valores físicos aceitos | 6/6 | 194 | 9 palavras, profundidade 2 | Vetor fixo de dez posições. |

Nenhum ensaio da 10F.2 registrou divisão por zero, overflow, underflow, acesso fora do vetor, colisão de pilha, opcode incompatível ou overflow do buffer. Os observadores distinguiram a sentinela de entrada rejeitada do aviso de faixa visual para resultados válidos. O pior piso de pilha foi 87. O executável maior usa 194 das 1.024 palavras disponíveis.

## Continuidade para 10F.3

- Preservar temporários vivos ao redor de chamada e separar argumentos de chamadas aninhadas.
- Emitir literais largos sem truncamento, tratar relações usadas como valores ou emitir diagnóstico explícito e validar os campos das instruções.
- Centralizar o epílogo de `main` e usar SYSCALL 4 no perfil de usuário do SO.
- Introduzir SP lógico 255 e guarda de pilha entre dados estáticos e frames.
- Validar o tamanho dos executáveis e propagar falhas do lexer, parser e backend à CLI.

As sondas da 10F.1 permanecem disponíveis. A 10F.2 não exige mudanças no compilador, na ABI ou no hardware aprovado.

[Correções nos fontes](CORRECOES_PROGRAMAS.md) · [Domínios e indicação de erro](DOMINIOS_ENTRADA.md) · [Resultados e reprodução](RESULTADOS_TESTES_PROGRAMAS.md) · [Comparação entre versões](COMPARACAO_10F1_10F2.md) · [Sondas da 10F.1](../../10f1/testes/sondas/)
