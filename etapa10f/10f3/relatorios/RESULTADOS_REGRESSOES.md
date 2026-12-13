# Regressão no ModelSim sobre a 10E

Os **74 casos aprovados na 10F.2 passaram com os executáveis `user-so`**, incluindo os 29 casos de regressão, 42 de fronteira e três de concorrência. Também passaram cinco cenários concorrentes adicionais, totalizando 79 rodadas e 103 encerramentos. A referência de entrada e saída é a lista de casos da 10F.2. O critério compara cada palavra e sua posição no buffer e confere a apresentação e o menu. Em entradas rejeitadas nos programas pertinentes, verifica também a ausência de chamadas e acessos ao vetor. [Resultados por caso e PID](../evidencias/modelsim/resultados.json)

Nos dez programas, a bancada monitora o PC lógico, o SP, a faixa de cada acesso privado, os vetores estáticos de dez posições, a divisão por zero, os indicadores de overflow e underflow e a capacidade do buffer. Em concorrência, confere os 64 registradores e o PC no ERET. Cada PID foi encerrado uma vez por SYSCALL 4. O último término entrou no PC 32 e o shell retornou ao menu no PC 163 após apresentar os resultados em ordem. Resultados válidos acima de oito dígitos mantiveram a palavra inteira no buffer.

| Cenário | Quantum | Saídas por PID | IRQs | Cargas | Retomadas conferidas |
|---|---:|---|---:|---:|---:|
| Fibonacci e GCD | 512 | 1, 1 | 1 | 3 | 1 |
| Duas instâncias de somaAte | 4 | 1, 1 | 95 | 1 | 95 |
| Fibonacci válido e fatorial rejeitado | 4 | 1, 1 | 9 | 11 | 9 |
| Fibonacci recursivo e GCD | 4 | 1, 1 | 565 | 567 | 565 |
| Dez instâncias de Pascal com entrada 10 | 512 | 55 em cada PID | 40 | 1 | 40 |
| Dez instâncias de GCD com pares distintos | 512 | 1 em cada PID | 3 | 1 | 3 |
| Guarda e somaAte | 4 | 65.538 e 125.250 | 74 | 76 | 74 |
| Guarda em dois PIDs com o mesmo ID | 4 | 65.538 e 82 | 74 | 1 | 74 |

Na primeira linha de guarda, o PID 0 termina por falta de espaço e o PID 1 continua até concluir somaAte. Na segunda, os PIDs usam a mesma imagem de código e entradas diferentes. A assinatura estática 77 do PID que falha é conferida no encerramento. O outro PID conclui com SP restaurado. [IDs distintos](../evidencias/modelsim/guarda_concorrente.log) · [Mesmo ID](../evidencias/modelsim/guarda_mesmo_id.log)

## Reprodução

No diretório principal, com Python 3.12, GCC e ModelSim 19.1, execute na ordem abaixo. Os scripts compilam o C- com GCC, copiam as fontes RTL da referência para a pasta temporária do Windows e montam o catálogo com o empacotador da 10C, usando o kernel extraído da imagem aprovada da 10E. Os logs ficam na área de evidências. `--saida` permite indicar outra pasta para guardar uma nova execução.

```powershell
python -B etapa10f/10f3/testes/sondas_10f3.py A
python -B etapa10f/10f3/testes/sondas_10f3.py B
python -B etapa10f/10f3/testes/sondas_10f3.py C
python -B etapa10f/10f3/testes/validar_10f3.py --jobs 4
```

Imagens completas e manifestos por catálogo. [Programas](../evidencias/modelsim/hd_10f3.mem) · [Manifesto dos programas](../evidencias/modelsim/hd_10f3.json) · [Guarda](../evidencias/modelsim/hd_guarda.mem) · [Manifesto da guarda](../evidencias/modelsim/hd_guarda.json)
