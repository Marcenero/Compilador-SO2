# Correções do compilador na 10F.3

## 10F.3A — Inteiros, relações, codificação e falhas

O token inteiro e a AST carregam a palavra como `uint32_t`. O lexer lê decimal com verificação de faixa. A geração mantém os 32 bits no intermediário. Para 0–16.383, emite LOADIM. Para valores maiores, decompõe a palavra em dígitos de base 8.192. LOADIM inicializa o dígito mais alto. MULTI por 8.192 e ORI acrescentam os dígitos restantes, todos representáveis no campo de 14 bits. A ULA e o comparador da 10E continuam operando sem sinal.

As seis relações materializam 0 ou 1 com branch para frente, LOADIM e JUMP. A geração de `if` e `while` continua usando branches diretos quando a condição é relacional; o retorno do laço usa JUMP. Atribuição usada como valor produz diagnóstico explícito no intermediário.

O montador lê rótulos e conta instruções em uma passagem. Na segunda, valida cada formato antes de codificar a imagem em memória. Confere opcode, aridade, registradores, imediatos sem sinal, endereços de dados e alvos de controle. Branch com rótulo usa alvo − (PC+1) e rejeita deslocamento negativo. O montador de segmento com origem explícita continua apto a montar destinos absolutos dentro das 2.048 posições físicas; a compilação C- exige alvos dentro da imagem de usuário.

A CLI elimina a saída binária anterior antes de compilar. Propaga falhas do lexer, parser, verificação semântica, geração intermediária, Assembly e montagem. Uma falha de validação deixa o binário ausente. A saída só é aberta após validar a imagem inteira. Falha de escrita remove a saída parcial. Os nomes fixos de intermediário e Assembly continuam sujeitos ao diretório da execução; os scripts compilam isoladamente.

## 10F.3B — Chamadas e escopos

Os operandos de uma chamada são avaliados da esquerda para a direita. O intermediário emite o grupo ARG da chamada externa depois de concluir todas as chamadas internas. Um valor escalar global que precise sobreviver a efeitos de uma avaliação posterior é copiado para um temporário antes dela. Vetores são passados pelo endereço lógico. Uma chamada a `input()` cujo valor é descartado ainda executa IN.

Temporários virtuais recebem registradores físicos reutilizados quando termina o intervalo entre primeiro e último uso. No intermediário atual, um temporário pertence à avaliação de uma expressão e os dois caminhos de uma relação atribuem ao mesmo temporário. Antes de JAL, o chamador preserva os registradores com intervalo que cruza essa chamada. Em seguida restaura esses registradores em ordem inversa e usa r62 para o valor retornado. A recursão deixa os temporários de outras ativações intactos. Se a pressão simultânea ultrapassar o banco disponível, o compilador emite diagnóstico.

Os locais escalares e parâmetros fixos continuam sendo preservados pelo chamador. As globais ficam fora desse salvamento. Vetores locais ganham armazenamento por ativação e base em r60. Assim, um callee pode modificar um vetor do chamador por referência, inclusive em chamada recursiva, sem ter a modificação apagada pela restauração. O símbolo vinculado pelo parser acompanha os operandos do intermediário. Isso mantém distintas as declarações homônimas e identificadores como `t3`.

## 10F.3C — Perfil e epílogo

`--profile user-so` usa SP 255, limite de 1.024 palavras, guarda de pilha e SYSCALL 4. O epílogo de `main` é comum à queda natural e aos retornos explícitos. Nas rotas de retorno explícito, r62 conserva o valor avaliado. As opções legadas continuam disponíveis. [ABI e perfis](ABI_DEFINITIVA.md) · [Guarda de pilha](GUARDA_PILHA.md)

## Arquivos modificados

| Arquivo | Finalidade |
|---|---|
| `cminusLex.l` | Leitura de literais de 32 bits e diagnóstico de erros léxicos. |
| `cminusSintSem.y` | AST sem sinal, vínculo de símbolo, validação de vetor, argumentos e retornos, opção de perfil e propagação de falhas. |
| `cminus.tab.c`, `cminus.tab.h`, `lex.yy.c` | Arquivos regenerados com Bison 3.8.2 e Flex 2.6.4. |
| `parser_context.c`, `parser_context.h` | Limites de argumentos, configuração de perfil e dados de símbolos. |
| `code_generator.c`, `code_generator.h` | Relações, argumentos avaliados em ordem, operandos de escopo, temporários virtuais e retorno de erro do intermediário. |
| `geradorAssembly.c`, `geradorAssembly.h` | Literais largos, temporários físicos, preservação em chamadas, vetores locais, layout, epílogo e guarda. |
| `geradorBinario.c`, `geradorBinario.h` | Validação de codificação e publicação do binário. |

[Resultados das sondas](RESULTADOS_SONDAS.md) · [Artefatos e inventário](../evidencias/compilacao/inventario.json)
