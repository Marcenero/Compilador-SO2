# Etapa 10F.3 — Compilador e ABI definitiva de usuário

A 10F.3 foi validada no ModelSim com o hardware e o kernel experimental da 10E. Os dez programas C- foram recompilados a partir dos fontes aprovados na 10F.2. Passaram os 74 casos anteriores e cinco novos casos concorrentes. As sondas tiveram 31 simulações aprovadas e 41 verificações de CLI e montagem aprovadas. [Sondas](RESULTADOS_SONDAS.md) · [Regressões](RESULTADOS_REGRESSOES.md)

| Bloco | Resultado |
|---|---|
| A | Literais de 0 a 4.294.967.295, relações materializadas em 0 ou 1, validação de campos da ISA e falhas propagadas à CLI. |
| B | Temporários vivos preservados através de chamadas, argumentos aninhados avaliados da esquerda para a direita e vetores por referência. |
| C | Perfil explícito `user-so`, PC 0, SP 255, 256 palavras privadas, até 1.024 palavras de código e epílogo de `main` por SYSCALL 4. Reservas de pilha são verificadas antes da escrita. |
| D | Dez executáveis independentes do PID. Mesmos domínios e sentinela 65.537. Fatorial e Fibonacci conservam a recursão. O maior executável ocupa 219 palavras, e o maior pico dos programas é de 69 palavras de pilha. |

A guarda encerrou o PID que excedeu a fronteira, preservou a assinatura estática e permitiu a conclusão do outro processo. O teste inclui PIDs com IDs distintos e PIDs compartilhando o mesmo ID. A indicação 65.538 pertence à sonda e à convenção de diagnóstico desta ABI. A guarda cobre as reservas de pilha geradas pelo compilador. [ABI](ABI_DEFINITIVA.md) · [Guarda](GUARDA_PILHA.md)

As 36 referências SHA-256 do hardware inventariadas na 10F.1 conferiram. O empacotador da 10C preserva o kernel da imagem aprovada e troca os executáveis de usuário nos catálogos experimentais. As simulações usaram cópias temporárias fora do OneDrive. Esta etapa não incluiu Full Compilation, alteração de RTL ou programação da placa. [Hashes da 10E](../../10f1/evidencias/sha256_base_10e.txt) · [Manifesto integrado](../evidencias/modelsim/hd_10f3.json)

Os sete relatórios, as imagens, os manifestos, os Assembly, os binários, os logs e os scripts ficam em `etapa10f/10f3/`. A descrição das mudanças identifica os arquivos de lexer, parser, IR, Assembly e montagem. A comparação inclui o custo de geração da guarda e de preservação dos valores vivos. [Correções do compilador](CORRECOES_COMPILADOR.md) · [Comparação](COMPARACAO_10F2_10F3.md)

A 10F.4 poderá reutilizar literais, relações, chamadas, argumentos e organização de frames. A ligação do kernel exige pontos de entrada fixos em 0, 32, 40 e 41, inicialização de contexto na retomada em 32, endereçamento físico e operações privilegiadas. O fluxo de encerramento do kernel será próprio. O software de apresentação poderá associar 65.537 aos IDs dos programas que usam essa sentinela e mostrar uma mensagem de entrada rejeitada com os periféricos atuais. [Contrato de ligação](ABI_DEFINITIVA.md) · [Plano do kernel](../../10f1/relatorios/PLANEJAMENTO_KERNEL_C.md)
