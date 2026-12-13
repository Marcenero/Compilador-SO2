# Guarda de pilha de usuário

O gerador calcula o maior endereço estático S considerando 0–15, globais, vetores globais e posições fixas de locais e parâmetros. Os temporários vivos são guardados dinamicamente. Os vetores locais também são dinâmicos. O inventário registra S e o número de palavras de cada prólogo e grupo de salvamento do chamador. [Inventário](../evidencias/compilacao/inventario.json)

Uma reserva de k palavras ocupa de SP − k + 1 até SP. O compilador testa se **S + k ≤ SP ≤ 255** com comparações sem sinal antes da primeira escrita. A constante S + k é calculada pelo compilador. O gerador checa o prólogo do callee e o grupo do chamador, incluindo temporários vivos. O cálculo estático rejeita reservas que nunca caberiam, inclusive a combinação mínima de prólogo do chamador, seu salvamento e prólogo do callee. Uma falha dinâmica salta para o caminho de encerramento. Como a subtração só ocorre depois da verificação, o SP livre nunca se torna menor que S em uma sequência gerada.

O caminho de falha põe **65.538** em r62, tenta publicar essa palavra por OUT e encerra por SYSCALL 4. Ele abandona o frame corrente, que já não será retomado. Na bancada, o PC desse SYSCALL e r62 identificam a falha. O número é um diagnóstico da convenção desta etapa. Um programa arbitrário pode produzir o mesmo valor, e um buffer cheio pode descartar o OUT de diagnóstico. O encerramento continua funcionando nesse caso. O número 65.537 segue reservado pelo contrato dos dez programas para suas entradas rejeitadas.

| Sonda | Evidência |
|---|---|
| Frame de uma palavra com dados até 254 | O prólogo usa 255 e o retorno restaura SP 255. O dado estático 77 é apresentado. [Log](../evidencias/bloco_c/sim_guarda_exata_frame.log) |
| Recursão dentro do limite | Entrada 4 produz 81 e restaura SP 255. [Log](../evidencias/bloco_c/sim_guarda_interna.log) |
| Recursão exatamente no limite | Entrada 5 usa até a palavra 245, com S = 244; produz 82 e restaura SP 255. [Log](../evidencias/bloco_c/sim_guarda_exata_recursao.log) |
| Recursão além do limite | Entrada 6 chega com SP 244 antes da próxima reserva. Preserva o piso válido 245 e a palavra de assinatura 77 no endereço 243. A única saída é 65.538 e o processo sai por SYSCALL 4. [Log](../evidencias/bloco_c/sim_guarda_excede_recursao.log) |
| Guarda concorrente | O PID que falha termina. O outro PID conclui somaAte e a apresentação volta ao menu. Na segunda variante, dois PIDs compartilham o próprio binário da sonda e produzem resultados distintos. [IDs distintos](../evidencias/modelsim/guarda_concorrente.log) · [Mesmo ID](../evidencias/modelsim/guarda_mesmo_id.log) |

A guarda cobre reservas e operações de pilha emitidas pelo compilador. Acessos a vetores continuam dependentes dos limites verificados na lógica do programa. A proteção da 10E mantém o isolamento do bloco privado.
