# Preparação da 10F.1 — referência de hardware 10E

## Estado inicial dos projetos

| Projeto | Branch e commit | Estado local |
|---|---|---|
| Compilador | `main`, com upstream `origin/main`, em `898cc73e054a1e849a8219df777498e21e388f73` | 15 arquivos rastreados modificados e quatro removidos, todos no diretório de trabalho. Entre os não rastreados relevantes estão `algoritmos/`, os geradores Assembly e binário, saídas de compilação e os diretórios de auditoria das etapas 8 e 9. |
| FPGA | Indisponíveis no caminho indicado | O diretório está legível, mas não contém `.git` e o Git não encontrou repositório nos ancestrais. A classificação de mudanças locais e arquivos não rastreados depende dos metadados Git. |

[Inventário Git do compilador](../evidencias/git_compilador_inicial.txt) · [Consulta Git da FPGA](../evidencias/git_fpga_inicial.txt) · [SHA-256 da imagem, configuração e fontes da revisão](../evidencias/sha256_base_10e.txt)

## Contrato conferido no RTL

| Item | Comportamento da revisão 10E |
|---|---|
| Boot e vetores | BOOTLOAD (44) com ID 0 carrega o kernel e BOOTEND (42) transfere para PC 0. IRQ leva a 40 com o PC da instrução pendente preservado. HALT intermediário leva ao ERET em 41. O último encerramento leva a 32 e deixa o banco com o estado do último usuário. O controlador também reconhece SYSCALL com imediato 4 para encerramento de usuário. |
| Instruções e controle de fluxo | Opcode de 6 bits, registradores de 6 bits e imediatos com extensão por zeros. Branches usam PC + 1 + imediato; o shell usa branch invertido seguido de JUMP para saltos condicionais para trás. JUMP e JAL usam alvos absolutos lógicos. JAL grava PC + 1 em r63 e JUMPR lê seu alvo de registrador. Comparações ordenadas, divisão e resto na ULA operam sem sinal. |
| Instruções na RAM | Kernel em 0–1.023. Usuário entra no PC lógico 0 na janela física 1.024–2.047 e o PC fica limitado pelo tamanho do executável carregado. |
| Dados na RAM | Endereços diretos usam 20 bits, indiretos usam o registrador inteiro e a forma com deslocamento soma um imediato sem sinal de 14 bits com detecção de carry. O kernel acessa 0–4.095 fisicamente. O usuário acessa 0–255 lógicos, traduzidos para `1536 + 256 × PID + endereço`. A verificação de faixa retém o PC em acesso inválido e permite endereços válidos dentro do bloco, inclusive quando uma pilha crescente em profundidade invade dados estáticos. |
| Configuração privilegiada | CONFIG_SLOTS (40) só altera o estado no kernel em repouso. A extensão prepara `16 × PID + ID` para PIDs 0–9 e IDs 1–10. O comando de publicação exige máscara não vazia e preparação de cada PID incluído, publica o mapa e inicia a limpeza dos selecionados. O terceiro comando sinaliza fases 1–8 no topo interativo. INICIAR_USUARIO (45) consome uma configuração aceita. |
| Entrada e saída | IN espera a confirmação dos 15 switches e mantém PC, PID e quantum durante a espera em usuário. OUT de usuário guarda até 64 palavras de 32 bits a partir de `256 + 64 × PID`. As seguintes fixam overflow e são descartadas. LOAD físico em `896 + PID` retorna contagem em [6:0] e overflow em [7]. STORE privilegiado nessa janela é ignorado. OUT do kernel mostra até 99.999.999 e espera confirmação. |

O shell de referência mantém a quantidade na palavra física 16 e os IDs em 17–26. Após o último encerramento, o vetor 32 salta para a rotina que recompõe o estado a partir dessa área, percorre os PIDs em ordem crescente e apresenta somente índices abaixo da contagem. O topo tem quantum de 512 instruções de usuário concluídas. Os ensaios nominais da 10E também exercitam 4 e 1.024.

Foram consultados, sob `FPGA_ROOT`, `PONTO_DE_RETOMADA.md`, os sete documentos de `etapa10e/` indicados na especificação e `kernel_shell.py`, `etapa10d/BUFFERS_OUTPUT.md`, `etapa10c/MAPA_HD.md`, `etapa10c/gerar_hd.py`, `etapa10b/AUDITORIA_DIMENSIONAMENTO.md` e `etapa10b/evidencias/resultados.json`. A conferência do RTL seguiu as dependências de `etapa10e/etapa10e.qsf`, incluindo o processador, o topo, o módulo de PC, a unidade de controle, o extensor, a ULA, o banco de registradores e a RAM de dados.

## Controle do empacotamento e do ModelSim

O empacotador validou os dez hashes dos binários históricos contra o inventário 10B. Com o kernel nominal da 10E, de 234 palavras na origem 128 do HD, produziu uma imagem de 8.192 palavras com SHA-256 `5cc584afd2ea26e51f4f80d55b38cf6ebb1b8299763f626725703519b8bac0e7`, idêntica à referência. O catálogo ocupa cinco palavras por ID de 0 a 10, com prefixo reservado até 63. Cada entrada aponta para até 1.024 palavras e usa entrada lógica zero. [Manifesto reproduzido](../evidencias/manifesto_hd_controle.json)

| ModelSim 19.1 | Resultado |
|---|---|
| Shell nominal, quantum 512 | PASS · [Log](../evidencias/modelsim_nominal_512.log) |
| Shell nominal, quantum 4 | PASS · [Log](../evidencias/modelsim_nominal_4.log) |
| Shell nominal, quantum 1.024 | PASS · [Log](../evidencias/modelsim_nominal_1024.log) |
| Imagem dirigida, extremos de entrada e saída | PASS · [Log](../evidencias/modelsim_dirigido.log) |
| Máscara esparsa P1→2 e P9→3 | PASS · [Log](../evidencias/modelsim_esparsa.log) |

Os cinco controles rodaram em `%TEMP%/FPGA_10F1_CONTROLE_0c89c069`. Os casos nominais leram a cópia da imagem 10E. O executor gerou suas próprias imagens para os dois casos dirigidos. Os 84 casos herdados e os resultados de Fitter e TimeQuest pertencem às evidências da 10E. Esta execução cobre a preparação do ambiente e o controle da referência.

Para reproduzir a partir da raiz do compilador, use um destino novo em TEMP.

```powershell
$fpga = 'C:/Users/ohnom/OneDrive/Desktop/Unifesp/Lab. CD/FPGA'
$algoritmos = Join-Path (Get-Location) 'algoritmos'
$destino = Join-Path $env:TEMP ('FPGA_10F1_CONTROLE_' + [guid]::NewGuid().ToString('N'))
python -B "$fpga/etapa10e/validar_10e.py" preparar $destino --algoritmos $algoritmos
python -B "$fpga/etapa10c/gerar_hd.py" $algoritmos "$destino/controle.mem" "$destino/controle.json" --auditoria "$fpga/etapa10b/evidencias/resultados.json" --hd-referencia "$fpga/etapa10e/hd_10e.mem"
Get-FileHash "$destino/controle.mem", "$fpga/etapa10e/hd_10e.mem"
python -B "$fpga/etapa10e/validar_10e.py" shell $destino
```

## Pendências de integração

A auditoria 10B registra 27 simulações históricas. Busca gravou 1 no lugar do comprimento 10. Fibonacci perdeu um temporário entre chamadas. Primos entrou em laço após underflow de uma subtração. O fatorial com entrada zero atingiu os dados estáticos pela pilha, e entradas maiores exigem limites numéricos. Pascal com entrada 11 acessou a posição após o vetor. Os binários históricos usam SP 155. O gerador atual também define 155 como base padrão e escreve o Assembly e o binário em nomes fixos no diretório da execução. Use um diretório isolado ao compilar para proteger as saídas locais já existentes.

A parte restante da especificação da 10F.1 é necessária para definir o recorte da implementação. Assembly e binários de novos executáveis e suas validações permanecem pendentes. O ponto de retomada da FPGA deve receber o resumo quando essa integração for concluída, se houver permissão de escrita.
