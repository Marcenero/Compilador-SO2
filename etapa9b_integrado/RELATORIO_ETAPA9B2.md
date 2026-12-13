# Etapa 9B.2 — CONFIG_SLOTS no RTL experimental

## Resultado e escopo

**PASSOU nos cenários integrados descritos abaixo**, em cópia isolada do projeto e em simulação ModelSim. O kernel experimental executa a nova instrução; não se usa força hierárquica para configuração. Um único processo não recebeu IRQ de quantum nem iniciou salvamento/restauração após sua partida, e dois processos executaram com Round Robin. Não houve síntese Quartus nem execução física, e a cópia experimental ainda não foi integrada ao projeto FPGA original ou ao compilador.

## Opcode e interface

O opcode **40 (`101000`)** não possui caso na unidade de controle nem reconhecimento nos módulos de processador, boot ou encerramento originais consultados; era tratado pelo caso default sem efeitos de escrita. A tabela do montador anterior também não o atribuía. Nesta cópia foi definido `CONFIG_SLOTS` como `opcode[31:26]=40` e `imediato[25:0]` igual a 1, 2 ou 3:

| Valor | Palavra hexadecimal | Seleção |
|---:|---|---|
| 0 | `a0000000` | inválida; não inicia processo |
| 1 | `a0000001` | P0 |
| 2 | `a0000002` | P1 |
| 3 | `a0000003` | P0 e P1 |

Valores com bits [25:2] não zero também são inválidos. O controle da instrução é decodificado no `ProcessadorVerilog.v`; a unidade de controle continua usando o default sem escrita para esse opcode. As imagens de teste codificam a palavra diretamente; **o compilador C- e o montador não foram alterados** e ainda não aceitam o mnemônico novo.

`config_aceita` exige reset liberado, boot concluído e sem erro, fora do modo boot e do modo usuário, fora de tratador, nenhuma rodada em execução, gerenciador de contextos em espera, ausência de stall/HALT e de IRQ de quantum pendente, e Round Robin/troca de processos habilitados. Uma instrução emitida em modo usuário ou estado inseguro é ignorada, avança como instrução sem efeito de dados e não muda a configuração. Uma máscara inválida em condição segura bloqueia a partida até uma nova configuração válida. Não há trap nem registrador de status acessível ao kernel: o kernel futuro deve validar os valores antes de emitir a instrução. `config_aceita` e `config_invalida` são sinais internos observáveis para testes, não uma API de leitura por software.

Uma configuração válida ativa a nova política; na ausência de instrução aceita permanece o comportamento histórico. Para a política nova, a próxima `INICIAR_USUARIO` usa o PC fixo do slot escolhido, **64 ou 128**, em vez do imediato de destino; ela é permitida uma vez por configuração. Após o encerramento, uma nova partida requer outra configuração válida. No modo histórico a semântica anterior de `INICIAR_USUARIO` e seu imediato são preservados.

## Arquivos e lógica alterados

Todos os fontes experimentais estão em `etapa9b_integrado/`, copiados dos `VERILOG_FILE` da configuração Etapa 7. As versões pré-alteração dos cinco módulos modificados estão em `originais/`. Os caminhos originais fora da área de trabalho não foram alterados. Os módulos alterados na cópia são:

- `ProcessadorMIPS/ProcessadorVerilog.v`: validação privilegiada, habilitação opt-in, partida única, arbitragem de quantum e seleção do PC inicial.
- `EscalonadorVerilog/escalonadorRoundRobin.v`: máscara de elegibilidade separada dos estados originais; nenhum valor de `BLOQUEADO` foi reaproveitado. Um slot não selecionado pode ter o campo de estado `PRONTO`, mas é inelegível pela máscara e não entra em `outro_processo_pronto` ou no cálculo de todos finalizados.
- `TemporizadorQuantumVerilog/TemporizadorQuantum.v`: recebe habilitação e limpeza de quantum. Enquanto a política nova está ativa e não existe outro processo pronto, o quantum é inibido e seu contador e pendência são limpos; a saída de quantum também é mascarada combinacionalmente. Não foi adicionada ou desabilitada outra fonte de interrupção.
- `MemoriaContextosVerilog/memoriaContextos.v`: invalidação de ambas as validades mediante configuração aceita.
- `GerenciadorContextosVerilog/gerenciadorContextos.v`: configura identidade inicial, zera os 64 registradores do banco ao longo de 64 ciclos e impede progresso por stall até concluir. Contextos anteriores ficam inválidos; o outro slot é inicializado quando for selecionado pela primeira vez.

O kernel deve considerar que a inicialização **zera o banco de registradores**; não pode depender de valores anteriores ao comando permanecerem nele. A RAM de dados permanece intacta. Programas de uma segunda rodada devem inicializar suas variáveis ou adotar política explícita para dados persistentes; a bancada confirma que RAM[9] preserva o valor da rodada anterior antes de iniciar a seguinte.

O `CONFIG_SLOTS` não pode ser aceito com contexto em salvamento/restauração ou processo vivo. A inicialização é coordenada pelo mesmo pulso aceito, e a instrução seguinte fica parada até o gerenciador terminar; os testes verificam banco zerado e validades apagadas no início.

## IRQ pendente e término

Com dois processos executáveis, o tratamento anterior de quantum permanece ativo. Quando uma IRQ de quantum pendente coincide com `syscall 4`, o controle mantém a prioridade histórica da IRQ; a instrução de encerramento fica no PC salvo e é executada ao retomar o processo. Depois que um processo termina, o outro é retomado pelo caminho de encerramento existente; com somente ele elegível, não se aceita IRQ de quantum nem se realiza salvamento/restauração motivado por quantum. Uma IRQ de quantum antiga é mascarada e limpa quando a habilitação cai. Os cenários são testes direcionados, não uma prova formal de todas as interleavings.

## Imagens e comandos

`python etapa9b_integrado/testar_integrado.py` compila a cópia experimental dos fontes listados no QSF original com `vlog -sv` e executa `tb_9b.v` por `vsim -c`. As imagens de cada caso são geradas em diretório temporário usando o empacotador da 8B; a bancada e os `.mem` históricos não são alterados. P0/P1 usuais são os binários C- da 8B.9, com `--so-exit` e slots de dados distintos. Para casos de término antecipado e instrução de usuário inválida, são usadas pequenas sequências Assembly/binárias de teste.

`python etapa9b_integrado/gerar_imagem_exemplo.py` cria/conferiu `ram_ambos_experimental.mem` e `hd_ambos_experimental.mem` nesta pasta; seu kernel usa `CONFIG_SLOTS 3` e `INICIAR_USUARIO`, e os programas são os C- da 8B.9. As imagens são experimentais e não substituem as históricas.

`python etapa9b_integrado/testar_historico.py` compila a cópia modificada e executa a bancada histórica `teste_etapa6D3.v` com cópia temporária de sua imagem histórica. Logs estão junto aos scripts. Todas as simulações registraram `Errors: 0, Warnings: 0`.

## Testes integrados

| Caso | Resultado e evidência |
|---|---|
| Somente P0 | PASSOU: P0 em 64, resultado 12, uma finalização, 0 IRQs e 0 ERETs; após início nenhuma entrada na FSM de salvamento/restauração. `p0.log`. |
| Somente P1 | PASSOU: identidade P1, PC 128, resultado 18, uma finalização, 0 IRQs e 0 ERETs; sem salvamento/restauração após início. `p1.log`. |
| P0 e P1 | PASSOU: resultados 12/18, 12 IRQs e 13 ERETs, ambos finalizados; `ambos.log`. |
| P0 primeiro, P1 sobrevivente | PASSOU: IRQ coincidiu com syscall de P0, IRQ foi prioritária e P0 terminou uma vez após retorno; P1 terminou sem IRQ de quantum quando sozinho. `p0_termina.log`. |
| P1 primeiro, P0 sobrevivente | PASSOU: P1 terminou antes; P0 prosseguiu e terminou, sem IRQ de quantum enquanto sozinho. `p1_termina.log`. |
| Nenhum finalizado reativado | PASSOU nos casos de uma rodada: após ambos/selecionado terminar, a bancada observou 15 ciclos no PC 32 em modo kernel sem nova partida ou IRQ. |
| Máscara 00 e imediato 4 | PASSOU: rejeição, tentativa de início bloqueada e posterior configuração válida; `mascara_zero.log` e `mascara_larga.log`. |
| Usuário e kernel inseguro | PASSOU: tentativa em modo usuário ignorada; tentativa em PC 40 durante tratador ignorada. `usuario_tenta.log`, `kernel_inseguro.log`. |
| IRQ pendente e syscall | PASSOU: prioridade da IRQ observada e posterior término único em P0 e no cenário inverso. |
| Segunda rodada | PASSOU: primeira rodada com dois, segunda com P0; validade dos contextos zerada, 64 registradores zerados e RAM compartilhada preservada. `segunda_rodada.log`. |
| 6D.3 histórica | PASSOU com RTL experimental sem execução de CONFIG: 5 IRQs, 6 ERETs, 5 trocas, comportamento histórico do sobrevivente e zero erros. `historico.log`. |

A bancada verifica instruções e PCs contra os binários, identidade/elegibilidade dos processos, estados, IRQ/ERET e restauração dos 64 registradores para contextos previamente salvos. Não se afirma ausência de preempção por qualquer fonte futura: a política trata exclusivamente o quantum atual.

## Limitações para o shell

O kernel da imagem histórica não contém `CONFIG_SLOTS` e termina em HALT no endereço 32. O shell precisará de código próprio para validar máscara, apresentar seleção e escolher quando iniciar outra rodada. A instrução não fornece status de erro legível ao software; os perfis C- BIOS/kernel e a codificação pelo montador permanecem trabalho futuro. A seleção de programas no HD e seu carregamento por ID ainda não foram implementados. A memória de dados continua compartilhada e a configuração dos slots de dados da 8B.9 não é proteção de hardware. Não houve alteração do QSF/SDC nem validação de compilação física; não iniciar 9C antes de revisar e integrar formalmente esta cópia e as interfaces do shell.
