# Etapa 8B.9 — organização estática de dados e pilhas

## Resultado e alcance

**PASSOU no cenário solicitado de dois programas escalares com funções e pilhas**, usando a configuração Round Robin existente e `syscall 4`. A nova opção `--data-slot p0|p1` define endereços distintos para argumentos, variáveis e pilhas; sem a opção o comportamento histórico permanece. O teste observou o acesso à RAM, interrupções dentro das funções e restauração de contexto. Isto é organização estática para programas compatíveis e **não é proteção ou isolamento pelo hardware**.

O modo experimental rejeita vetores e parâmetros vetoriais, pois índices e endereços indiretos de vetores não são comprovadamente limitados. **Não existe verificação dinâmica de profundidade da pilha**: chamadas profundas ou recursão podem ultrapassar o slot e corromper variáveis ou outro processo. Não se afirma segurança para programas arbitrários; verificar previamente a profundidade e os acessos de cada programa e a compatibilidade do kernel usado. Não houve alteração de RTL, BIOS, kernel, escalonador, ISA, QSF, SDC, imagens `.mem` ou bancadas históricas.

## Auditoria de RAM e contexto

- `MemoriaDados/MemoriaDados.v` define 256 palavras de 32 bits. Qualquer endereço cujo bit acima de [7:0] esteja ativo é saturado em 255; não há exceção nem proteção por processo. Endereços indiretos `loadI`/`storeI` são calculados no caminho da ULA e chegam à mesma RAM compartilhada.
- Na imagem histórica **6D.3** examinada, o trecho de kernel/tratadores na RAM de instruções 0–63 contém `iniciar_usuario` em 0, `halt` em 32, `loadIM` em 40, `eret` em 41 e NOPs nas demais posições. Não há instruções de acesso à RAM de dados nesse trecho. Isso não prova que outros kernels ou tratadores não usem dados; a faixa 192–255 é uma reserva de política, não uma região de SO imposta pelo RTL.
- Na configuração histórica do compilador, argumentos de funções começam em RAM[0], variáveis/parâmetros em RAM[16], e `t61` inicia em 155. O gerador salva o frame da função chamadora e RA conforme necessário. `storeI REG t61; subi t61 t61 1` empilha na posição atual e decrementa; `addi t61 t61 1; loadI REG t61` incrementa e desempilha. Dados de funções e argumentos são posições fixas compartilhadas na configuração antiga.
- O gerenciador de contexto da configuração 6D.3 salva/restaura os 64 registradores e o PC, incluindo `t61`, `t62` e `t63`; a RAM de dados não é copiada por processo. O primeiro contexto de um processo novo é inicializado com registradores zero. O teste desta etapa verificou os registradores e dados ao retomar cada contexto salvo.

## Política opt-in

Os endereços são índices de palavras da mesma RAM, em decimal:

| Uso | P0 | P1 | Capacidade por processo |
|---|---:|---:|---:|
| Argumentos | 0–7 | 96–103 | 8 palavras |
| Variáveis e parâmetros escalares | 8–63 | 104–159 | 56 palavras |
| Pilha descendente | 64–95, `t61=95` | 160–191, `t61=191` | 32 posições de escrita |
| Reserva de política, não usada pelos programas testados | 192–255 | 192–255 | compartilhada/reservada |

Após 32 pushes, t61 aponta imediatamente abaixo da região da pilha; um push adicional invadiria a área de variáveis. O compilador não verifica essa condição em tempo de execução. O mapa não é uma garantia sobre outros códigos de SO. O empacotador não garante que o binário em cada endereço de instrução corresponda ao slot atribuído; essa associação é responsabilidade da integração.

`--data-slot p0` e `--data-slot p1` estão disponíveis apenas no perfil `user` e são compatíveis com `--so-exit`. O parser aloca escalares dentro do limite do slot; o gerador usa o início de argumentos e o topo de pilha do mesmo contexto, mantendo a convenção de chamadas. São rejeitados slot inválido/repetido, combinação com perfil não-user, mais de 56 posições de variáveis escalares, mais de oito parâmetros/argumentos e declarações de vetores no modo opt-in. O modo não reescreve números arbitrários de Assembly. A API e as opções históricas permanecem com argumentos a partir de 0, variáveis a partir de 16 e SP 155.

Exemplos de compilação dos testes: `cminus --profile user --so-exit --data-slot p0 p0.cm` e o mesmo comando com `p1`; as saídas Assembly são montadas com `montar 64` e `montar 128`, respectivamente. A variável de resultado de P0 usa RAM[9] e a de P1 RAM[105]; os parâmetros ficam em RAM[8]/RAM[104], e os argumentos em RAM[0]/RAM[96].

## Arquivos

Alterados nesta etapa: `parser_context.h`, `parser_context.c` (configuração por compilação), `cminusSintSem.y` e `cminus.tab.c` (opção, limites e rejeição de vetores), `geradorAssembly.c` (argumentos, parâmetros e SP configuráveis), `README.md` (uso e limites). Havia modificações anteriores no checkout e elas foram preservadas. O parser gerado existente foi atualizado junto com a gramática; regeneração com Bison 3.8.2 não foi repetida, pois o Bison disponível é 2.4.1.

Criados em `etapa8b/etapa8b9`: cópias dos arquivos anteriores, `p0.cm`, `p1.cm`, Assembly e binários de cada programa, `preparar.py`, `tb_8b9.v`, `simular.py`, `modelsim_8b9.log`, `regressoes.py`, `regressoes.log` e este relatório. As imagens RAM/HD são construídas em diretório temporário pelo empacotador da 8B; nenhuma imagem histórica é sobrescrita.

## Programas e execução

Ambos os programas têm a mesma estrutura: `int dobro(int n) { return n + n; }` e `void main(void) { int resultado; resultado = dobro(N); }`. P0 usa N=6, P1 N=9. O compilador é executado com seus slots e `--so-exit`; o montador usa origem 64 para P0 e 128 para P1. Cada binário tem 27 palavras: P0 ocupa instruções 64–90 e P1 128–154. A imagem HD experimental preserva a referência de kernel/tratadores em 0–63 e as palavras históricas de 91–127; o bloco de boot tem 155 palavras, carregado na RAM a partir de zero. O HD e a RAM históricos não são alterados.

`python etapa8b/etapa8b9/preparar.py` compilou os dois programas, confirmou Assembly, posições e limites, comparou byte a byte dez programas históricos antes/depois com e sem `--so-exit`, e testou rejeição de vetores, 57 variáveis, nove parâmetros e opções inválidas: **PASSOU**. `python etapa8b/etapa8b9/simular.py` empacotou a imagem em área temporária e executou o RTL atual com `vlog -sv` e `vsim -c`, bancada `tb_8b9.v`: **PASSOU**. O log detalha comandos, PC, instruções e acessos.

A bancada monitora no clock da CPU os acessos de leitura habilitados e as escritas efetivas de usuário à RAM; verifica o endereço bruto 0–255 e se pertence ao processo corrente. Para cada IRQ salva uma fotografia dos 64 registradores e das 96 posições/validade do slot do processo; quando ele é restaurado, confere todos esses valores antes de voltar a executar. A amostragem de leitura é por ciclo do clock CPU, não uma listagem de cada leitura física repetida no clock de 50 MHz. A bancada compara também as palavras carregadas e as instruções executadas com os binários, verifica pilhas e resultados e impõe limite de 3.000.000 ciclos de 50 MHz.

Evidência em `modelsim_8b9.log`:

- P0 gravou argumento 6 em RAM[0], parâmetro em RAM[8], usou a pilha em 95 e 94 e deixou resultado **12 em RAM[9]**; P1 usou RAM[96], RAM[104], pilha 191 e 190 e deixou **18 em RAM[105]**.
- Os endereços de retorno guardados em RAM[94] e RAM[190] eram respectivamente 83 e 147 e permaneceram corretos no fim. Em IRQ dentro das funções, SP/RA foram observados, por exemplo P0 SP=94/RA=83 e P1 SP=190/RA=147.
- Ocorreram **12 IRQs, 13 ERETs, 6 IRQs dentro das funções e 12 restaurações conferidas**. Na restauração, os 64 registradores e as 96 células e bits de validade do slot do processo correspondiam à fotografia de sua IRQ anterior, demonstrando que o outro processo não as alterou nesse intervalo.
- Ambos terminaram com `syscall 4`, t61 restaurado aos seus valores iniciais, estados finalizados e PC do kernel 32. O ModelSim reportou `Errors: 0, Warnings: 0`.

## Regressões e pendências

`python etapa8b/etapa8b9/regressoes.py` executou em cópias temporárias a suíte 8B.8 e, por sua cadeia de regressão, testes 8A, perfis/origem/imagens 8B, 8B.6, simulações 8B.7, dez exemplos e bancada histórica 6D.3: **PASSOU**; ver `regressoes.log`. O teste histórico de `return` em main sem `--so-exit` continua observando a falha antiga, conforme esperado, e não representa sucesso funcional desse modo.

Pendências: garantir ou verificar estaticamente a profundidade de pilha, definir tratamento seguro de vetores e seus índices, avaliar recursão e chamadas arbitrárias, integrar mapas com outros kernels e programas, preservar a semântica de compartilhamento intencional e validar fisicamente na FPGA. O modo atual não provê verificação de acesso nem proteção de memória. A Etapa 8C não foi iniciada.
