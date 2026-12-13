# Interface kernel e compilador

```powershell
cminus --profile kernel-so --kernel-link caminho/vetores.asm caminho/kernel.cm
```

Execute o compilador em uma pasta de trabalho isolada. A CLI publica IR, Assembly ligado e binário nos nomes fixos usuais. O perfil exige `main` sem parâmetros e `void retomar(void)`. A entrada do kernel é fornecida pelo prefixo Assembly. Retorno explícito ou queda de `main` termina em HALT privilegiado. As chamadas C- mantêm parâmetros, resultados, reservas de frame, temporários vivos, relações e literais da ABI 10F.3. A CLI rejeita `--so-exit` e `--data-slot` no perfil privilegiado.

| Assinatura C- | Instrução e efeito | Registradores CPU afetados pela emissão direta |
|---|---|---|
| `void kpreparar(int par)` | `config_preparar`, opcode 40, subcomando 0. Prepara o PID em [7:4] e o ID em [3:0]. Os demais bits do valor são zero. | t0 recebe o par. |
| `void kpublicar(int mascara)` | `config_publicar`, opcode 40, subcomando 1. Publica máscara em [9:0] e inicia a limpeza dos slots aceitos. Requer máscara não vazia e preparação de todos os PIDs ativos. | t0 recebe a máscara. A configuração e o despacho seguem a inicialização de contexto do hardware. |
| `void kfase(int fase, int dados)` | `config_fase`, opcode 40, subcomando 2. Captura o payload da fase. Exige literal de 1 a 8 e o grava no campo [3:0]. | t0 recebe o payload. |
| `void kiniciar(void)` | `iniciar_usuario 0`, opcode 45. Consome a configuração aceita e despacha por catálogo com PC lógico 0. Se recusada, segue para a instrução seguinte. | O compilador não atribui registradores nesta emissão. O hardware define o contexto do primeiro usuário se aceitar. |
| `int kler(int endereco)` | `loadI`, opcode 20, com endereço físico computado. Lê dados, buffers e metadados conforme o mapa da 10E. | t0 recebe o endereço. O registrador temporário de destino recebe o valor. Se descartado, o destino é t1. |
| `int input(void)` | IN, opcode 36. Aguarda o valor dos switches e sua confirmação. | Temporário de destino, ou t0 se o valor for descartado. |
| `void output(int valor)` | OUT, opcode 37. Em kernel, apresenta o valor e aguarda confirmação. | t0 recebe o valor. |
| Entrada Assembly em PC 41 | ERET, opcode 39. O hardware usa o PC e o banco restaurados para continuar o usuário selecionado. | Sem atribuição Assembly. O hardware gerencia o contexto. |

Nos subcomandos de CONFIG_SLOTS, [25:24] vale `01`, [23:22] codifica o subcomando e [19:14] contém o registrador fonte. [21:20] e [13:4] são zero. Somente a fase ocupa os quatro bits baixos. A ULA continua sem sinal. O montador valida formato, registradores e campos. A CPU decide se a operação pode alterar estado e não retorna status em registrador. O shell valida os dados de seleção antes de configurar.

O front-end declara os cinco intrínsecos privilegiados apenas em `kernel-so`. O montador `user-so` recusa os mnemônicos de CONFIG_SLOTS, INICIAR_USUARIO, ERET e as instruções de BIOS. O montador segmentado legado conserva o caminho anterior. A montagem do kernel recusa SYSCALL, operações de BIOS e ERET fora de 41. A leitura física de `kler` usa LOADI existente. As gravações da sessão usam STORE e STOREI gerados para variáveis C-.

| Arquivo | Mudança |
|---|---|
| `cminusSintSem.y`, `cminus.tab.c`, `cminus.tab.h` | Perfil, CLI, assinaturas, validação do literal de fase e ponto de retomada. Parser regenerado com Bison 3.8.2. |
| `parser_context.c`, `parser_context.h` | Registro opcional do caminho do prefixo Assembly. |
| `kernel_intrinsecos.h` | Nomes e assinaturas compartilhados pela análise semântica e pelo gerador. |
| `geradorAssembly.c` | Emissão dos intrínsecos, inclusão do prefixo, guarda privilegiada e fluxo final do kernel. |
| `geradorBinario.c`, `geradorBinario.h` | Montagem privilegiada com limite, validação de vetores e codificação tipada de CONFIG_SLOTS. |
| `Makefile` | Dependência do cabeçalho de intrínsecos. |

Os dez binários `user-so` recompilados com esse compilador conferiram byte a byte. [Evidências da CLI, montagem e SHA-256](evidencias/compilador/resultados.json)
