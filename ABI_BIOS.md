# ABI de boot do perfil `bios-so`

## Decisão de arquitetura

Referências locais conferidas em 7 de dezembro de 2026. O compilador parte de `ProjetoCompiladoresAtualizado`, com a ABI de usuário da 10F.3 e a ligação do kernel da 10F.4. O processador parte de `Unifesp/Lab. CD/FPGA/ProcessadorSO_POST`. A outra cópia de trabalho tem o mesmo top-level, ROM e SOF. A diferença encontrada no núcleo é de espaço em branco. O SOF de referência tem SHA-256 `2fab6b6f801c9f37e3c7cefc290eb02b10604f91a10ef3598914b4437d021264`.

Em modo boot, o seletor busca na ROM combinacional. A CPU conserva o acesso ao banco de registradores e à ULA, e `acesso_dados_cpu` desabilita as portas convencionais de dados. As portas físicas são arbitradas pelos controladores de hardware. O PC dos branches usa `PC + 1 + imediato` com imediato de 14 bits sem sinal. O retorno de um laço usa JUMP. O reset limpa o banco de registradores antes da execução. A sequência começa por NOP no PC 0, conforme o arranque da referência.

O perfil reaproveita o lexer, a gramática, a tabela de símbolos, as quádruplas, o alocador de intervalos de temporários, a emissão de literais e a montagem de duas passagens. A tradução da BIOS usa t0–t2 como auxiliares e divide t3–t59 entre os escalares locais e os temporários. As variáveis ficam em registradores fixos durante `main`, com identidade por escopo. t60–t63 ficam reservados. O compilador rejeita pressão excedente de registradores. Cada registrador utilizado é limpo antes de BOOTLOAD, restabelecendo o estado inicial da referência para a entrada do kernel.

O montador permite as instruções de operação em registradores, materialização de literais, desvios diretos e controles de boot. O par BOOTLOAD 0 e BOOTEND deve ser único e consecutivo quando presente. Um desvio direto para BOOTEND é inválido. A CPU fica parada em BOOTLOAD enquanto o hardware aprova as RAMs, valida o HD, copia e compara as 328 palavras. O controlador autoriza BOOTEND somente depois dessas fases e redireciona o PC para zero em modo privilegiado.

Os metadados são extraídos na segunda passagem do montador. Cada HALT tem imediato zero e o código de diagnóstico é armazenado à parte, com a associação ao PC efetivamente montado. O conversor da ROM verifica essa associação e o par de boot no binário. Fora da imagem, a ROM entrega HALT e código 14. O watchdog existente continua supervisionando a sequência.

## Subconjunto de C-

A fonte define uma única função `void main(void)`. Ela admite declarações escalares locais de tipo `int`, escopos de bloco, atribuições como comandos, expressões inteiras, comparações, `if`/`else` e `while`. Os literais decimais vão de 0 a 4.294.967.295. Os valores têm representação de 32 bits e as operações seguem a ULA da ISA, inclusive as relações sem sinal. Um literal que ultrapasse o imediato de 14 bits é materializado com dígitos de 13 bits, MULTI e ORI. A geração mantém as operações expressas no fonte, inclusive quando os argumentos são constantes.

O código deve atribuir valor aos locais antes de lê-los. O alocador reserva um registrador distinto para cada declaração, inclusive em escopos aninhados, e reutiliza temporários cujos intervalos terminaram. A ABI suporta até 57 locais quando a função dispensa temporários, com limite combinado de 57 para os locais e os temporários simultaneamente vivos. O retorno de `main` e a queda ao fim da função emitem HALT de código 14.

O perfil rejeita globais, vetores, parâmetros, chamadas convencionais, recursão, I/O interativo, operações do kernel e `SYSCALL`. A imagem acomoda até 1.024 palavras, com rótulos resolvidos dentro da imagem. Um laço usa branch para a frente e JUMP no retorno ao começo.

## Intrínsecos

| Assinatura | Emissão |
|---|---|
| `void bcarregar(int id)` | Limpa os registradores usados pela BIOS e emite `BOOTLOAD 0` (44). O argumento deve ser o literal 0. |
| `void bfinalizar(void)` | Emite `BOOTEND` (42). O montador exige que suceda BOOTLOAD, sem desvio direto para BOOTEND. |
| `void bfalha(int codigo)` | Emite `HALT` (35), com imediato zero. O argumento deve ser um literal de 1 a 14. |
| `int band(int a, int b)`, `int bor(int a, int b)`, `int bxor(int a, int b)` | AND, OR e XOR em registradores. |
| `int bmove(int a)`, `int bslt(int a, int b)` | MOVE e SLT em registradores. |

No Assembly, `halt 0 C` contém o imediato da ISA e o código de diagnóstico do montador. O código `C` vai apenas para `bios.metadados.json`. Esse arquivo declara a origem, a quantidade de palavras, os PCs do par de boot e o mapa PC→código. O mapa de símbolos contém os endereços resolvidos na montagem. A publicação de um binário requer montagem e gravação bem-sucedidas.
