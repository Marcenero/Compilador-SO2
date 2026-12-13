# Etapa 8B — implementação incremental e limites

## Estado

**Parcial; não pronta para a Etapa 8C.** Há seleção de perfis, montagem Assembly com origem explícita, empacotamento experimental e simulação da imagem histórica reconstruída. A compilação C- para BIOS e kernel está bloqueada explicitamente: o RTL não especifica uma ABI C-, política de pilha, pontos de entrada e saída ou recursos C- para todas as operações privilegiadas. A BIOS ROM e o kernel permanecem intactos. Não foi demonstrada BIOS nem kernel produzidos de C-.

## Arquivos

- Alterados nesta etapa: `cminusSintSem.y` e `cminus.tab.c` (seleção de perfil); `geradorBinario.c` e `.h` (nova API opt-in de origem). Havia alterações locais anteriores na árvore, que foram preservadas.
- Novos: `etapa8b/montar.c`, `criar_imagens.py`, `testar_perfis.py`, `testar_origem.py`, `testar_imagens.py`, `testar_modelsim.py`, logs ModelSim e cópias de linha de base `cminus_pre_8b.tab.c`, `cminusSintSem_pre_8b.y`, `geradorBinario_pre_8b.c`.
- A auditoria 8A e este relatório registram as etapas. Os arquivos de teste 8A foram executados e seus resultados gerados novamente.

## 8B.1 — perfis

`cminus [--profile user|bios|kernel] [arquivo.cm]`: `user` é padrão; sem arquivo lê stdin. `user` explícito ou implícito usa o mesmo gerador anterior. `bios` e `kernel` são reconhecidos, mas retornam erro antes de ler entrada ou gerar saídas. Perfil inválido, repetido ou sem valor é rejeitado. Argumentos adicionais antes ignorados agora são rejeitados; o uso normal de um arquivo e o stdin foram preservados. A rejeição não apaga arquivos existentes: não interpretar saída antiga como resultado de uma execução falha.

Teste: `python etapa8b/testar_perfis.py`. **PASSOU**: dez exemplos, comparando byte a byte intermediário, Assembly e binário contra driver anterior à 8B; perfil padrão, `--profile user` nas duas posições e stdin; perfis inválidos/incompletos, BIOS/kernel bloqueados e preservação de arquivo existente. A linha de base é a cópia do parser gerado no início da etapa e fontes pré-existentes, não um executável histórico externo.

## 8B.2 — inicialização e encerramento

Nenhuma alteração funcional. User mantém `loadIM t61 155`, `jump main` e `halt` ao final do arquivo. `return` explícito gera `jumpR t63`, inclusive em `main`; não se presume que alcance o HALT. `input`/`output` mantêm seu tratamento atual. A BIOS RTL executa a sequência de referência com `bootload` e `bootend`; o kernel pode iniciar usuário com `iniciar_usuario` e o tratador pode retornar com `eret`; `syscall 4` é tratado como encerramento de usuário, não como substituto comprovadamente equivalente a todo uso de HALT. As escolhas de prólogo, pilha, término e semântica C- para BIOS/kernel exigem especificação e testes próprios. O montador codifica as instruções privilegiadas da 8A, mas o gerador C- não as emite automaticamente.

## 8B.3 — endereço e montagem

Em `gerarBinarioComOrigem`, a origem explícita de 0 a 2047 ajusta os PCs nas duas passagens; labels em `jump`/`jal` recebem endereços absolutos, e branches usam destino − (PC + 1). Verifica-se se a imagem cabe na RAM de 2048 palavras e rejeitam-se labels de branch não encontrados. A API antiga continua com origem 0 e comportamento anterior. O binário produzido contém apenas palavras do segmento, sem padding de origem: a colocação é responsabilidade do empacotador. OperandOS numéricos absolutos não são relocados; o montador não verifica colisões entre segmentos nem prova destinos numéricos válidos.

Uso do utilitário: `gcc -Wall -I . etapa8b/montar.c geradorBinario.c -o etapa8b/montar.exe`, depois `etapa8b/montar.exe 64 entrada.asm segmento.txt`. `python etapa8b/testar_origem.py` **PASSOU** origens 0/64/128, salto absoluto, branch para frente, extremo da RAM, overflow e erro para label ausente/branch negativo. As regressões 8A e de perfil foram repetidas após a alteração e passaram.

**Branch negativo permanece bloqueado:** `ExtensorDeSinal/extensorDeSinal.v` estende os 14 bits com zeros e `SomadorBranchVerilog/somadorBranch.v` soma ao próximo PC. Complemento de dois seria interpretado como grande deslocamento positivo, e não como retrocesso. O montador anterior rejeita offsets negativos; preservou-se esse comportamento. Uma correção exige decisão sobre ISA/hardware ou estratégia de geração diferente e testes específicos.

## Mapa confirmado e limites

Endereços são índices de palavras de 32 bits, em espaços distintos:

| Espaço | Endereços e evidência |
|---|---|
| ROM BIOS | `BiosROM.v`: reset/PC 0; instruções fixas 0–4; default NOP. Não lê arquivo de imagem. |
| RAM instruções | 11 bits, 0–2047; boot copia a imagem selecionada para 0 e reinicia PC em 0. `ProcessadorVerilog.v`: tratador encerramento 32, IRQ 40, caminho especial de continuação 41. Contextos configuram PCs iniciais P0=64 e P1=128; estes são valores da configuração/teste atual, não regiões isoladas pelo hardware. Não há mapa geral de limites por processo confirmado. |
| HD simulado | 13 bits, 0–8191. Controlador usa tabela com base `ID*5`: ativo, ID, início no HD, quantidade, quinta palavra não consultada por este controlador. Início validado em 64–8191, quantidade 1–1024; carregador valida somas e destino RAM. Na imagem 6D.3, ID 0, início HD 128, tamanho 141; a mesma imagem contém kernel e áreas de usuário. |
| RAM de dados | 8 bits, 256 palavras; endereços acima da faixa são saturados em 255. O compilador usa SP inicial 155. Não se infere isolamento de dados entre processos. |

Fontes: `BIOSVerilog/BiosROM.v`, `ProcessadorMIPS/ProcessadorVerilog.v`, `ControladorBootVerilog/ControladorBoot.v`, `CarregadorProgramasVerilog/carregadorProgramas.v`, `MemoriaInstrucoes/memoriaInstrucoes.v`, `MemoriaDados/MemoriaDados.v`, `HDSimuladoVerilog/HDSimulado.v` e imagem/testbench 6D.3. A leitura completa dos arquivos não estabelece um mapa definitivo para kernel crescente ou múltiplos programas arbitrários.

## 8B.4 — imagens experimentais

`python etapa8b/criar_imagens.py --id 0 --hd-start 128 --segment 0 kernel.txt --segment 64 p0.txt --ram ram_nova.mem --hd hd_novo.mem` combina segmentos previamente montados em suas origens, preenche lacunas com NOP, emite texto `$readmemb` e cria tabela compatível com o controlador. Aceita múltiplos `--segment ORIGEM ARQUIVO`, apenas um ID ativo por imagem e até 1024 palavras no bloco de boot. Rejeita segmentos sobrepostos, dados malformados, limites e saídas existentes; a origem deve corresponder à usada na montagem. As posições são escolhidas por quem monta a imagem, não inferidas do conteúdo ou validadas como seguras para o SO. Os arquivos criados são experimentais e não substituem imagens históricas.

`python etapa8b/testar_imagens.py` **PASSOU** conteúdo RAM/HD, metadados, NOP em lacunas, limites, colisões e não sobrescrita. Não há geração automática de C- para BIOS/kernel. O `case` fixo da ROM não lê `.mem`: integrar uma BIOS gerada depende de uma futura decisão e mudança autorizada ou outro procedimento de validação, não executado aqui.

## 8B.5 — verificação integrada

- `python etapa8a_auditoria/testar_etapa8a.py`: **PASSOU** 35 casos dirigidos, cinco palavras BIOS para ID_BOOT=0 e dez regressões. Executado antes e após mudanças.
- `python etapa8b/testar_perfis.py`, `testar_origem.py`, `testar_imagens.py`: **PASSOU**, como descrito acima.
- `python etapa8b/testar_modelsim.py`: **PASSOU** a bancada histórica original 6D.3 com cópia isolada da imagem histórica, RTL atual e `vlog -sv`. Log `etapa8b/modelsim_6d3.log`: 5 IRQs, 6 ERETs, 5 trocas, 64 registradores, 10/12 instruções, zero erros/avisos.
- `python etapa8b/testar_modelsim.py --gerada`: **PASSOU** a mesma bancada com imagem reconstruída pelo empacotador a partir dos segmentos da imagem histórica; tabela e conteúdo do bloco conferidos palavra a palavra. Log `etapa8b/modelsim_6d3_gerada.log`. Isto verifica o fluxo de empacotamento, não execução de código C- de BIOS/kernel nem reposicionamento de código arbitrário.

GCC MinGW 8.1 compila o parser gerado existente. Foi tentado `bison -d cminusSintSem.y -o etapa8b/parser_verificacao.c`, mas o Bison local 2.4.1 falhou em `%define parse.error verbose`; o arquivo gerado existente registra Bison 3.8.2. O driver foi aplicado tanto na gramática quanto no parser gerado; regeneração completa requer Bison compatível e não foi validada nesta máquina.

Nenhum Verilog, QSF, SDC, imagem `.mem` histórica, testbench histórico ou lógica de SO foi alterado. Para concluir 8B faltam contrato e geração C- de BIOS/kernel, integração da BIOS autorizada e validada, resolução do problema de branches, mapa/relocação completos e validação integrada dos artefatos gerados. Não se recomenda iniciar 8C com base apenas nestes testes.
