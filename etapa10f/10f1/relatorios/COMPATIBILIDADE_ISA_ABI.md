# Compatibilidade com a ISA 10E e proposta de ABI

## Compatibilidade observada

| Contrato da 10E | Compilador e validação |
|---|---|
| Imediatos de 14, 20 ou 26 bits com extensão por zeros | Os dez binários cabem nos campos usados. O montador verifica o intervalo de branch, mas mascara outros campos. A sonda de literal 16.384 vira zero em LOADIM. Materializar literais maiores no gerador e validar os campos no montador. |
| Comparações ordenadas, DIV e REM sem sinal | A sonda sem sinal obtém divisão 2.147.483.647, resto 1 e comparação maior que zero verdadeira para a palavra produzida por 0 − 1. Definir a semântica do perfil e materializar operações assinadas por software se forem exigidas. |
| Branch = PC+1+imm14 | O montador calcula alvo − (PC+1) para rótulos e rejeita deslocamento negativo. IF e WHILE encaminham branches para frente. A volta do laço usa JUMP. Para branches para trás em Assembly, usar condição invertida com deslocamento 1, seguida de JUMP absoluto. |
| JUMP e JAL absolutos lógicos. JUMPR por registrador | Rótulos montados a partir de zero. Foram conferidos os alvos diretos de todos os binários, o PC+1 em r63 a cada JAL e o destino de cada JUMPR com chamada aberta. |
| Registradores especiais | `t61 = r61 = SP` descendente. `t62 = r62` contém o retorno inteiro. `t63 = r63` guarda RA. O callee preserva o link. `t0–t2` materializam operandos e `t3–t60` são a área pretendida para temporários. |
| PC inicial zero e janela de 1.024 palavras | Os dez começam com `loadIM t61 155` no PC 0 e JUMP para `main` no PC 1. O maior novo binário tem 194 palavras. A CLI monta com origem zero e o empacotador impõe o limite de 1.024. |
| Dados lógicos 0–255, traduzidos pelo PID | Nenhum endereço direto dos dez binários passa de 38. Vetores e pilha usam endereçamento indireto. O ID referencia o código e o PID determina o bloco de dados. Dois PIDs com o ID de somaAte produziram resultados independentes sob preempção com uma carga de código. |
| Encerramento | HALT e SYSCALL 4 encerram usuário. A bancada conferiu opcodes 35 e 38 e chegada a PC 32 no último término. O JUMPR de `main` padrão falha por convenção do compilador. |

[Contrato de referência](BASE_10E.md) · [Inventário de alvos e endereços](../evidencias/compilacao/inventario.json) · [Resultados](RESULTADOS_TESTES_PROGRAMAS.md)

## ABI proposta para 10F.3

1. **Entrada.** Criar um perfil específico para usuário do SO, por exemplo `user-so`, com PC lógico 0 e SP lógico 255. Preservar o comportamento das opções históricas. Montar a partir de zero e carregar o mesmo binário para qualquer PID.
2. **Dados.** Usar 0–15 para 16 palavras de argumentos e uma alocação fixa de globais, parâmetros e locais a partir de 16. Escalar ou ponteiro ocupa uma palavra. Vetores declarados ocupam palavras contíguas e vetores parâmetro recebem uma base lógica. Validar quantidade de argumentos e limites estáticos antes da emissão.
3. **Chamadas.** Preservar r61, retorno em r62 e link em r63. Manter o salvamento de RA no callee. O chamador preserva locais e temporários vivos através da chamada, incluindo argumentos externos em avaliação durante chamadas internas. Separar as listas de argumentos por chamada. Uma análise local de vivacidade ou spill conservador por expressão mantém a mudança no backend.
4. **Proteção da pilha.** Determinar o maior endereço estático por executável, S. Para empilhar k palavras, exigir SP ≥ S + k antes da primeira escrita, pois a última escrita fica em SP − k + 1. Vigiar prólogos e salvamentos do chamador. Rejeitar frames individuais inviáveis na compilação, delimitar domínios recursivos e encaminhar uma falha de guarda a um epílogo com diagnóstico.
5. **Saída.** Centralizar retorno explícito ou queda de `main` em SYSCALL 4. Distinguir o valor em r62 dos resultados publicados com OUT. Conferir tamanho, endereços, alvos e opcodes antes do empacotamento.

SP 255 acrescenta 100 palavras livres se posições estáticas e frames forem mantidos. Para fatorial, o maior endereço estático é 18 e a faixa teórica de pilha cresce de 137 para 237 palavras. Com entrada zero, ainda falta o caso-base. O resultado de 13! excede 32 bits qualquer que seja o SP. A guarda proposta complementa a proteção do bloco da 10E sem exigir extensão da RAM.
