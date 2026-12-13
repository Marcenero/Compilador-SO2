# Implementação do kernel em C-

A lógica do shell está em [kernel.cm](fontes/kernel.cm). O arquivo Assembly contém os vetores e os pontos de entrada que inicializam o contexto. O gerador insere as instruções privilegiadas nas chamadas aos intrínsecos.

| Função C- | Responsabilidade |
|---|---|
| `quantidade` | Mostra a fase de quantidade, recebe um valor de 1 a 10 e repete a solicitação após confirmação da tela de erro. |
| `selecionar` | Solicita um ID de 1 a 10 para cada PID consecutivo. Permite repetição, monta a máscara, prepara a associação com `16 * PID + ID` e grava o ID após validar a entrada. |
| `main` | Seleciona a rodada, indica execução, publica a máscara e despacha. Se a partida for recusada, o fluxo volta à seleção. |
| `retomar` | Recupera a máscara persistente e percorre somente os bits ativos, em ordem crescente de PID. Ao concluir, mostra a fase 8 e aguarda um clique. |
| `apresentar` | Lê o metadado físico, sinaliza processo vazio ou overflow e apresenta as palavras válidas na ordem de produção. |

Para cada PID ativo, `meta % 128` extrai os bits 6:0. Como o metadado só tem oito bits, `meta >= 128` consulta o bit 7. O endereço físico inicial é `256 + 64 * PID` e o laço avança até a contagem retornada por `896 + PID`. O payload da fase 5 é `PID + 16 * ID + 256 * contagem + 32768 * indice`. As fases 6 e 7 recebem apenas a combinação PID/ID. Um clique separado após a fase 8 volta ao menu. O último número permanece visível até esse clique.

O menu preenche PIDs consecutivos a partir de P0. A publicação aceita a máscara esparsa definida na 10E, e a apresentação percorre a máscara persistente também nesse caso. No ensaio dirigido, o mesmo código C- de apresentação leu somente os metadados de P1 e P9 e a palavra válida de P9. [Bancada e log](evidencias/shell/esparso.log)

O hardware mantém a BIOS, o catálogo, o controle de faixa, a proteção dos blocos de usuário, o escalonamento, o contexto, a recarga da janela de código, o INPUT global, a captura de OUTPUT, o debounce e a interface física. O kernel envia as fases já disponíveis. A palavra de 32 bits sai do buffer intacta, enquanto o LCD e os displays aplicam o limite físico de 99.999.999.

## Diagnósticos na demonstração

O LCD preserva PID, ID e índice. A indicação textual específica exigiria uma fase ou outro sinal que a interface aprovada não disponibiliza para esses valores. A apresentação mantém o valor bruto, inclusive quando ele coincide com um código de diagnóstico.

- **65.537** é a sentinela de entrada rejeitada de fatorial, Fibonacci, Pascal, potência e primos. Ela é distinguível dos resultados válidos desses executáveis nos domínios aprovados. Por exemplo, 65.537 é primo, expoentes zero e um produzem resultados abaixo dele, e potências válidas de expoente maior que um e base maior que um são compostas. [Domínios da 10F.2](../10f2/relatorios/DOMINIOS_ENTRADA.md)
- **65.538** é o valor emitido pela guarda da ABI em caso de falta de pilha. O formato do buffer guarda palavras, contagem e overflow. Ele não registra a origem de cada palavra. Os dois valores continuam numéricos para o catálogo, inclusive para novas imagens dirigidas. [Guarda da ABI de usuário](../10f3/relatorios/GUARDA_PILHA.md)
- Em uma falha de pilha do próprio kernel, ele emite 65.538 por OUT privilegiado e fica no HALT após a confirmação. O reset físico reinicia o sistema. [Ensaio da guarda privilegiada](evidencias/shell/guarda_kernel.log)
