# ABI definitiva de usuário

`cminus --profile user-so fonte.cm` gera um executável independente do PID. Ele começa no PC lógico 0, tem até 1.024 palavras de 32 bits e usa os 64 registradores da ISA. O programa endereça dados lógicos de 0 a 255. A 10E faz a tradução para o bloco privado do PID corrente. [Contrato 10E](../../10f1/relatorios/BASE_10E.md)

| Recurso | Convenção |
|---|---|
| r0–r2 | Auxiliares do gerador. |
| r3–r59 | Temporários. Preservados pelo chamador quando vivos através de JAL. |
| r60 | Base dos vetores locais da ativação, FP. Uma função que atribui FP salva e restaura o valor anterior. |
| r61 | SP. Inicial 255. Aponta a próxima posição livre. |
| r62 | Valor de retorno. A queda natural de `main` no perfil SO escreve zero. |
| r63 | RA. JAL escreve PC+1. A função chamada salva RA e restaura no retorno. |
| Dados 0–15 | Área de até 16 argumentos. Escalar é passado por valor; vetor por base lógica. |
| Dados a partir de 16 | Alocação fixa de globais, parâmetros e escalares locais. Vetor global ocupa palavras contíguas. Vetor parâmetro ocupa uma palavra com sua base. |
| Vetor local | Palavras contíguas na pilha, abaixo do FP anterior salvo. r60 aponta ao menor endereço da região. |

O chamador avalia argumentos da esquerda para a direita, grava seus valores na área comum e guarda os escalares e parâmetros do seu frame e os temporários vivos. O callee copia os argumentos para as posições de parâmetro. Ao retornar, o callee restaura FP e RA quando aplicável. O chamador restaura os temporários e as posições locais. A restauração exclui as globais e o conteúdo dos vetores passados por referência.

O SP desce a partir de 255. Push grava na posição corrente antes de decrementar. Pop incrementa e lê. O prólogo reserva uma palavra para RA em funções comuns e, quando há vetores locais, uma para o FP anterior e as palavras dos vetores. As reservas de entrada e de chamada são conferidas antes de qualquer escrita de pilha.

O fluxo de `main` converge para SYSCALL 4, incluindo retornos explícitos e queda. As saídas a apresentar permanecem as palavras publicadas por OUT. Cada processo encerra uma vez. Ao término do último PID, o hardware vai para PC 32 do kernel e o shell aprovado da 10E consome os buffers.

## Opções legadas

O perfil padrão `user` mantém SP 155 e encerra `main` por HALT. `--profile user --so-exit` mantém SP 155 e termina por SYSCALL 4. `--data-slot p0|p1` mantém as regiões antigas, com SP 95 ou 191 e oito argumentos, e continua rejeitando vetores. Esses slots são exclusivos do perfil legado. `bios` e `kernel` continuam reconhecidos com diagnóstico de geração C- indisponível. A proteção de pilha em execução pertence ao perfil `user-so`.

## Reuso na 10F.4

O kernel poderá reutilizar materialização de literais, comparações, chamadas, argumentos, registradores especiais e análise de frames. Precisará de perfil ou ligação próprios, com acesso físico explícito, configuração do mapa PID→ID e fases de apresentação, e seções com PC 0, 32, 40 e 41 fixos. O trampoline de retomada em 32 deverá reconstruir registradores e pilha com a sessão armazenada em RAM privilegiada. A saída por SYSCALL 4 é uma convenção de usuário. O kernel terá fluxo de controle próprio.

Uma mensagem para a sentinela 65.537 pode ser implementada no software de apresentação associando o valor ao contrato do ID do programa e usando os periféricos já existentes. Uma mensagem textual específica depende da interface escolhida na ligação do kernel. A 10E apresenta 65.537 como número decimal no display. [Planejamento da ligação](../../10f1/relatorios/PLANEJAMENTO_KERNEL_C.md)
