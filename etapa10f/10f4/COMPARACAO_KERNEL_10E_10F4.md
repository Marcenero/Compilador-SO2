# Comparação dos kernels 10E e 10F.4

A bancada do shell rodou com quantum 512 sobre o mesmo RTL e os mesmos dez executáveis aprovados da 10F.3. A imagem de controle inclui as 234 palavras do kernel extraído da imagem 10E. O empacotador ajusta a origem de cada executável conforme o tamanho do kernel. As duas execuções repetem a mesma sequência de botões, switches e programas. [Imagem de controle](imagens/hd_controle_10e_10f3.json) · [Medições por rodada](evidencias/shell/resultados.json)

| Recurso | Kernel 10E | Kernel 10F.4 |
|---|---:|---:|
| Total na janela de 1.024 palavras | 234 | 328 |
| Maior PC ocupado | 233 | 327 |
| Palavras de dados usadas na rodada de dez PIDs, sem pilha | 11 | 25 |
| Pico de pilha do shell em palavras | 0 | 4 |
| Último fim exclusivo do catálogo experimental | 1.579 | 1.673 |

O total cresce 94 palavras, ou 40,2%. A 10E concentra o estado de execução em registradores e usa 11 posições para a sessão. A 10F.4 acessa as mesmas 11 posições persistentes, 13 posições de escalares e parâmetros e o slot 0 de argumentos. O pico de quatro palavras cobre dois endereços de retorno e os dois escalares de `retomar` salvos enquanto `apresentar` executa.

## Latências do shell

| Evento medido em ciclos da CPU de 1 MHz | 10E | 10F.4 |
|---|---:|---:|
| Confirmação da quantidade até o primeiro INPUT de ID | 8 | 44 |
| Confirmação do último ID até a aceitação da publicação | 13 | 64 |
| Publicação até início de usuário na rodada de dez PIDs | 2.889 | 2.889 |
| Último encerramento até a primeira apresentação | 30 | 133 |
| Confirmação da fase 8 até o menu aguardar quantidade | 5 | 21 |

Os contadores de instruções concluídas, excluindo IN e OUT, mostram o trabalho adicional de endereçamento, chamadas e frames. Na rodada com dez PIDs, a seleção passou de 138 para 482 instruções. A apresentação de 129 palavras e o retorno ao menu passaram de 1.240 para 4.423. O maior aumento entre os marcos de tela medidos foi de 103 ciclos, equivalentes a 103 µs no clock da CPU. A latência de publicação e partida foi igual em cada rodada medida. A bancada conferiu a ordem e os valores apresentados nas duas imagens.

[Log de controle](evidencias/shell/controle_10e_512_vsim.log) · [Log do kernel compilado](evidencias/shell/nominal_512_vsim.log) · [Instrumentação](testes/monitor_shell.vh)
