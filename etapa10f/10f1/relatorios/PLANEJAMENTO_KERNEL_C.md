# Planejamento do kernel definitivo em C-

O kernel Python da 10E gera 234 palavras. Preserva o prefixo herdado de 160 palavras com exceção dos vetores 0 e 32. Emite o menu a partir de 160 e a apresentação a partir de 194. O empacotador lê a entrada ID 0, hoje na origem 128 do HD. A BIOS a copia para o início da RAM de instruções. [Referência e RTL consultados](BASE_10E.md)

## Vetores e retomada

| PC | Palavra nominal | Requisito para ligação |
|---:|---|---|
| 0 | `7c0000a0` · JUMP 160 | Boot redireciona a 0. O salto pode apontar ao trampoline inicial do futuro kernel, que estabelece SP e entra na rotina C- de menu. |
| 32 | `7c0000c2` · JUMP 194 | O último HALT ou SYSCALL 4 redireciona a 32. A apresentação começa com o banco de registradores deixado pelo último usuário. Um trampoline próprio redefine SP e chama a apresentação, que recupera a sessão da RAM. |
| 40 | `4430004d` · LOADIM r3,77 | IRQ redireciona a 40 com o EPC da instrução que seria executada. Preservar a palavra herdada e a sequência até 41 na primeira ligação. |
| 41 | `9c000000` · ERET | Todo HALT com outro PID apto salta diretamente para 41. A restauração de contexto e a disponibilidade de código precedem o retorno de ERET. Conservar o ERET nesse endereço. |

Os quatro redirecionamentos foram conferidos em `ProcessadorVerilog10E.v`. Uma ligação com prefixo Assembly pode fixar os vetores, resolver rótulos lógicos e preencher lacunas. Os trampolines podem usar JAL para funções C- seguido de JUMP de retorno seguro. Isso estabelece RA no callee e cria um frame novo no caminho por PC 32. O perfil kernel precisa controlar o prólogo, o HALT final e a emissão de SYSCALL 4.

## Suporte mínimo

| Operação C- proposta | Emissão ou ligação |
|---|---|
| `preparar_pid(par)` | CONFIG_SLOTS, opcode 40, extensão [25:24]=01, subcomando [23:22]=00, registrador em [19:14], demais bits zero. O valor é 16 × PID + ID para PID 0–9 e ID 1–10. |
| `publicar_slots(mascara)` | Mesmo formato, subcomando 01. Máscara de dez bits e diferente de zero. Cada PID ativo deve ter sido preparado. A publicação inicia a limpeza e consome as marcas. A instrução não disponibiliza status em registrador. |
| `fase_X(payload)` | Mesmo formato, subcomando 10, fase em [3:0] de 1 a 8. Usar intrínsecos por fase ou exigir fase constante. O payload combina PID, ID, contagem e índice com fatores 1, 16, 256 e 32.768. |
| `iniciar_usuario()` | Opcode 45 com campo zero. Na execução por catálogo o hardware redireciona ao PC lógico zero. A operação requer kernel em repouso, publicação válida e código pronto. A instrução seguinte lida com uma partida recusada. |
| `ler_fisico(endereco)` | LOAD indireto, opcode 20. O modo privilegiado já dá endereçamento físico. Um intrínseco pode carregar um endereço computado para as janelas 256–895 e 896–905. STORE físico só precisa ser exposto se facilitar o layout da sessão. |
| Máscaras e constantes | ANDI com 127 e 128 para contagem e overflow. DIV e REM podem servir para extrair campos. Para a escala 32.768 da fase 5, usar 4.096 × 8 ou expandir o literal corretamente no gerador. |
| Entrada e saída | Reusar IN e OUT. Quando um clique serve só de confirmação, guardar o valor de `input()` em variável ou emitir um intrínseco que sempre executa IN. |

CONFIG_SLOTS pode ganhar mnemônicos tipados no montador ou ser emitido em pequenos wrappers Assembly. Um mapa de ligação deve conferir 0, 32, 40 e 41 e garantir que código e alvos caibam em 1.024 palavras. Para a RAM de kernel, partir de SP 255 e reservar a sessão, os argumentos e dados estáticos por endereço. As palavras do buffer começam em 256.

## Responsabilidade do C-

1. Exibir menu, quantificar de 1 a 10 processos, validar IDs, permitir repetição, construir a máscara e persistir a seleção. Preparar e publicar uma vez, indicar a fase de execução e iniciar usuário. A seleção contígua começa em P0. A API privilegiada também admite máscaras esparsas.
2. Manter sessão na RAM física 0–255. As palavras 16 e 17–26 da referência podem continuar como quantidade e IDs se o mapa de dados reservar esses endereços. Os trampolines reconstroem os registradores que usam, inclusive SP.
3. Na apresentação, recuperar a sessão e percorrer os PIDs ativos em ordem crescente. Consultar metadados em 896 + PID, tratar processo vazio e overflow e ler cada palavra válida de 256 + 64 × PID + índice. Preservar 32 bits e a confirmação física do OUT.
4. Após a última apresentação, mostrar o fim da rodada, aguardar o clique e voltar ao menu no mesmo boot. A lógica de seleção, persistência, consumo de metadados e navegação fica em C-. As rotinas Assembly apenas ligam vetores e operações de fronteira.

Na implementação posterior, medir tamanho antes do empacotamento e exercitar retomada após estado arbitrário do banco, IRQ, HALT intermediário, SYSCALL 4, seleção inválida, IDs repetidos, rodadas sucessivas, usuário aguardando INPUT, buffer vazio, 64 saídas, overflow e palavras acima da faixa visual.
