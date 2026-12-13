# Resultados das regressões

ModelSim 19.1 executou as bancadas com cópias temporárias da 10E fora do OneDrive. O quantum nominal foi 512 ciclos de instrução de usuário concluída. Os ensaios dirigidos usaram quantum 4. A reprodução da suíte do shell também incluiu quantum 1.024.

| Grupo | Aprovados | Cobertura |
|---|---:|---|
| Programas da 10F.2 com os binários aprovados da 10F.3 | 74/74 | 29 regressões, 42 fronteiras e três cenários concorrentes. |
| Concorrência adicional da 10F.3 | 5/5 | Recursão, dez instâncias de Pascal, dez de GCD e duas rodadas dirigidas da guarda de usuário. |
| Shell 10E com o kernel compilado | 5/5 | Nominais com 512, 4 e 1.024, cenário dirigido e máscara esparsa. |
| Serviços dirigidos adicionais | 2/2 | Guarda do kernel com quantum 4 e controle do shell experimental com quantum 512. |
| Sondas do compilador | 32/32 | As 31 do relatório 10F.3 mais `relacoes_contextos`, também presente no script do bloco C. |
| CLI e montagem herdadas | 41/41 | Mesmas verificações da 10F.3. |
| CLI e montagem privilegiadas | 31/31 | Perfil, sintaxe e operandos, vetores, proteção da montagem e limite de 1.024 palavras. |
| Hashes dos executáveis de usuário | 10/10 | Recompilação em TEMP e confronto com os .txt aprovados e com o catálogo empacotado. |

## Programas e retomada

Nas 79 rodadas, a bancada conferiu 103 encerramentos por SYSCALL 4 e a apresentação de 769 palavras. Ela validou os endereços privados, vetores e pilha, comparou PC e 64 registradores nas retomadas por ERET e verificou a RAM persistente antes da partida e ao entrar em 32. O monitor adicional conferiu SP e FP no boot e na retomada, as leituras físicas de metadados e valores, a ausência de SYSCALL no kernel e o retorno ao menu por fase e INPUT. O pico do SP do kernel foi de quatro palavras de pilha em todos os casos integrados.

| Cenário | Quantum | Resultados | IRQs e retomadas de usuários |
|---|---:|---|---:|
| Fibonacci válido e fatorial rejeitado | 4 | Resultados legítimo e 65.537 em seus PIDs | 9 |
| Duas instâncias de somaAte | 4 | Duas saídas, um código carregado | 95 |
| Fibonacci recursivo e GCD | 4 | Dois resultados em concorrência | 565 |
| Dez instâncias de Pascal | 512 | 550 palavras, 55 por PID | 40 |
| Dez instâncias de GCD | 512 | Dez palavras, uma por PID | 3 |
| Guarda e somaAte | 4 | 65.538 e 125.250 | 74 |
| Guarda com duas instâncias do mesmo ID | 4 | 65.538 e 82 | 74 |

As duas imagens dirigidas de guarda de usuário instanciam o binário de sonda aprovado da 10F.3 no catálogo de teste. O caso `somaAte` com 32.767 completou 458.788 instruções e 622.655 ciclos de rodada. A primeira execução atingiu o limite de dois minutos do processo ModelSim. A repetição ampliou o prazo do processo desse caso, com os mesmos limites de instruções e ciclos simulados, e conferiu 536.854.528 no buffer.

[Resultados das 79 rodadas](evidencias/programas/resultados.json) · [Dez Pascal](evidencias/programas/dez_pascal.log) · [Dez GCD](evidencias/programas/dez_gcd.log) · [somaAte no limite](evidencias/programas/somaAte_switch_max_10f3.log)

## Shell e operações privilegiadas

Os casos nominais preservaram as seleções de 1, 2, 5 e 10 processos, IDs repetidos e distintos, recusas de entrada e rodadas consecutivas. O ensaio dirigido conferiu confirmação prolongada, INPUT global, um buffer vazio, dois buffers com 64 resultados, overflow somente depois da 65ª tentativa, valores 99.999.999, 100.000.000 e 4.294.967.295 e resets durante configuração, INPUT e apresentação. A bancada verificou o próprio LCD, os oito displays, o mapa e a identificação de PID, ID e índice.

A configuração esparsa preparou P1→2 e P9→3. A bancada confirmou a recusa de dois pedidos de publicação inválidos, o mapa final, o banco com SP 5, FP 1.234, RA 4.321 e t0 = 999 ao atingir PC 32, e as leituras físicas 897, 905 e 832 após a retomada. P1 teve saída vazia e P9 apresentou 77. A guarda privilegiada preservou a assinatura 77 em RAM, exibiu 65.538 com SP 40 e reteve o PC no HALT após o clique.

[Shell e controle](evidencias/shell/resultados.json) · [Dirigido](evidencias/shell/dirigido_vsim.log) · [Esparso](evidencias/shell/esparso.log) · [Guarda do kernel](evidencias/shell/guarda_kernel.log)

## Reprodução

Da raiz do compilador, com GCC, Python 3.12 e ModelSim 19.1, execute os comandos abaixo. Cada script usa uma nova cópia em TEMP. `--saida` direciona os artefatos para outro diretório.

```powershell
python -B etapa10f/10f4/testes/validar_10f4.py --jobs 6
python -B etapa10f/10f4/testes/validar_shell_10f4.py
python -B etapa10f/10f4/testes/validar_compilador_10f4.py
foreach ($bloco in 'A','B','C') {
    python -B etapa10f/10f3/testes/sondas_10f3.py $bloco --saida "etapa10f/10f4/evidencias/sondas_$($bloco.ToLower())"
}
```

[CLI e montagem privilegiadas](evidencias/compilador/resultados.json) · [Sondas A](evidencias/sondas_a/resultados.json) · [Sondas B](evidencias/sondas_b/resultados.json) · [Sondas C](evidencias/sondas_c/resultados.json)
