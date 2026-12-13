# Etapa 9B — protótipo de controle de slots

## Estado

**Incompleta.** Foi criado e testado um protótipo isolado de máscara e quantum. Ele **não está conectado ao processador, ao kernel, à BIOS, ao gerenciador de contextos ou ao projeto Quartus**. Não comprova o critério principal no RTL integrado e não deve ser usado como implementação de produção. Nenhum arquivo do projeto FPGA externo, compilador, imagem `.mem`, QSF, SDC ou testbench histórico foi alterado.

Há uma decisão de interface privilegiada ainda não definida: o kernel atual não consegue gravar uma máscara nem solicitar reinicialização de contextos. A presente rodada documenta as alternativas antes de alterar a ISA ou o caminho de dados. Os sinais da bancada unitária são estímulos de teste e **não são uma interface utilizável pelo kernel**.

## Auditoria da configuração atual

O escalonador original reinicia com P0 `EXECUTANDO` e P1 `PRONTO`; 2 é `BLOQUEADO` reservado e 3 é `FINALIZADO`. O gerenciador de contextos tem dois slots, PCs iniciais 64 e 128, identidade inicial P0, 64 registradores por contexto e inicialização com zero para contexto ainda inválido. A RAM de dados é compartilhada e não é reinicializada por essa operação.

O temporizador original mantém pendência após o fim do quantum e a entrega ao controle de interrupção. Uma IRQ pendente tem prioridade sobre `HALT`/`syscall 4`; o PC de encerramento deve ser retomado depois, sem repetir ou perder seu efeito. Quando P0 ou P1 termina e o outro permanece executável, o escalonador evita retornar ao finalizado, mas o temporizador original continua gerando IRQ; o gerenciador pode salvar e restaurar o mesmo processo. A bancada histórica 6D.3 confirma esse caso.

Não há porta de software para marcar slots como inativos, mudar a identidade inicial, invalidar contextos ou zerar o temporizador entre rodadas. O estado de validade em `memoriaContextos.v` só tem reset global e sinais de salvamento, não um comando de nova rodada. Ao final, o fluxo atual chega ao endereço 32, que na imagem 6D.3 contém HALT de kernel. O kernel precisará de um caminho controlado para preparar outra rodada; zerar registradores não limpa a RAM de dados.

## Alternativas de interface a definir antes da integração

1. **Registradores mapeados em memória privilegiados:** adicionar decodificação para comando/máscara e estado, acessível apenas em modo kernel. A RAM atual satura endereços fora de 0–255 em 255; interceptar endereços altera o caminho de dados e precisa preservar explicitamente esse comportamento para usuário e endereços não reservados. São necessários handshake, sinal de ocupado/erro e política para comandos em momentos inseguros.
2. **Nova instrução privilegiada:** altera a ISA, exige opcode/formato, decodificação, documentação e suporte no montador/compilador; os opcodes não atribuídos não foram apropriados nesta etapa.
3. **Porta externa de configuração:** útil para prototipagem, mas exige adaptador privilegiado ou outro caminho real antes que o kernel consiga utilizá-la. Uma porta ou sinal dirigido somente pelo testbench não satisfaz esse requisito.

Em qualquer alternativa, a aceitação deve ser condicionada a kernel em estado seguro, sem processos vivos nem salvamento/restauração em andamento; o comando precisa invalidar contextos, inicializar identidade e registradores do primeiro processo e limpar o estado do quantum de modo coordenado. O valor `00` deve bloquear uma nova partida. Uma segunda rodada deve tratar dados remanescentes da RAM explicitamente. Não foi escolhida nem implementada uma dessas interfaces no projeto principal.

## Cópia segura e protótipo

As cópias de referência dos seis módulos auditados estão em `originais/`. Arquivos novos em `experimental/`:

- `controle_slots.v`: modelo independente com máscara `01`, `10`, `11`, `00` inválida; estado `INATIVO` distinto de `FINALIZADO`; escolha inicial e saída de habilitação de quantum. O estado inicial padrão modela dois processos.
- `quantum_condicional.v`: modelo independente que mascara a saída e limpa contador/pendência quando o quantum está desabilitado; não controla outras fontes de interrupção.
- `tb_controle_slots.v`: bancada **unitária**, que dirige o sinal abstrato de segurança; verifica combinações e eventos dos modelos, sem instanciar CPU ou gerenciador de contextos.

A condição `configuracao_segura` é uma **pré-condição fornecida pelo ambiente**, não é uma verificação de privilégio ou de estado de contexto. O protótipo não inicializa registradores, não configura `processo_atual` da CPU, não redireciona PC nem invalida a memória de contextos. O estado `INATIVO` reutiliza neste modelo o valor 2 antes reservado a `BLOQUEADO`; essa decisão tem impacto na expansão futura para processos bloqueados e precisa ser revista antes de integração. O protótipo é apenas uma opção de projeto, não uma proposta aprovada de ISA.

Na unidade, desabilitar quantum oculta imediatamente a saída de IRQ e limpa a pendência no clock seguinte. Isto **não resolve por si só** a arbitragem integrada quando IRQ e HALT ocorrem no mesmo ciclo: deve-se preservar ou especificar a prioridade atual e demonstrar que o encerramento não é perdido ou duplicado. O contador e a pendência devem ser zerados ao configurar nova rodada. Fontes de IRQ futuras devem permanecer independentes desse controle.

## Simulações

`python etapa9b/testar_unidade.py`: **PASSOU teste unitário isolado** das máscaras, rejeição de `00`, configuração insegura, decisão de alternância, término em ambas as ordens, sobrevivente sem saída de IRQ do modelo, descarte de uma pendência após desabilitação e rejeição de configuração insegura sem perder um sinal de encerramento coincidente. O teste falhou inicialmente por amostragem antes da atualização combinacional da própria bancada; após ajuste da bancada, passou. Ver `unidade.log`.

`python etapa9b/testar_modelsim.py`: **PASSOU** a bancada histórica 6D.3 no RTL original, com cópia temporária da imagem histórica e biblioteca isolada; ver `modelsim_6d3.log`. Este teste confirma apenas a linha histórica, inclusive sua IRQ que retorna ao próprio sobrevivente; não comprova a nova política.

| Teste solicitado | Estado integrado |
|---|---|
| T9B-01 e T9B-02: P0/P1 isolado | BLOQUEADOS — o protótipo não configura identidade, PC ou registradores da CPU. |
| T9B-03: Round Robin real | BLOQUEADO para a nova lógica; alternância de decisão passou apenas na unidade. |
| T9B-04 a 06: encerramento e sobrevivente | BLOQUEADOS para CPU/contexto; estados e quantum do modelo passaram apenas na unidade. |
| T9B-07: máscara 00 | BLOQUEADO no sistema; rejeição passou apenas na unidade. |
| T9B-08: IRQ simultânea a término | BLOQUEADO no sistema; mascaramento de pendência do modelo não comprova prioridade ou ausência de perda no controle real. |
| T9B-09: segunda rodada | BLOQUEADO — falta invalidação e inicialização segura dos contextos, registradores e temporizador integrados. |
| T9B-10: bancada histórica | PASSOU no RTL histórico, sem os protótipos; não é comparação da alteração integrada. |

## Próximos passos necessários

Definir e documentar a interface privilegiada efetiva e sua autorização; preparar em cópia isolada as alterações coordenadas de processador, escalonador, temporizador, gerenciador e memória de contextos; definir aceitação atômica de início/reinício e `00`; especificar prioridade de IRQ pendente versus término; executar T9B-01 a T9B-10 com programas reais, sem forçar hierarquicamente estados internos. Só depois considerar a interface de shell. Não há evidência, nesta etapa, de que um único processo na CPU atual deixe de sofrer preempção por quantum.
