# Comparação dos binários históricos e recompilados

Os SHA-256 dos dez fontes e dos dez binários históricos coincidem com os registrados no inventário da 10B. A comparação de conteúdo considera palavras de 32 bits e independe de CRLF ou LF. Sete executáveis foram reproduzidos palavra por palavra. A coluna de diferença conta posições divergentes e palavras extras no final, sem realinhar instruções após inserções.

| Programa | Palavras histórico → novo | Diferenças posicionais | Mudança determinante |
|---|---:|---:|---|
| busca | 89 → 89 | 1 | PC 60 passa a carregar o literal 10 para o comprimento. |
| fat | 58 → 58 | 0 | Mesmo caso-base e mesmo frame. |
| fib | 70 → 98 | 70 | Resultado da primeira chamada passa a uma local preservada no frame; foram adicionados slots 19 e 20 ao conjunto de diretos usado pelo binário. |
| gcd | 74 → 74 | 0 | Mesma recursão e resto por divisão, produto e subtração. |
| minmax | 91 → 91 | 0 | Mesmo vetor e comparações. |
| pascal | 103 → 103 | 0 | Mesmo vetor de dez palavras e laço limitado pelo valor de entrada. |
| potencia | 66 → 66 | 0 | Mesmo laço de multiplicação. |
| primos | 133 → 89 | 119 | A divisibilidade deixa de chamar um auxiliar por subtrações. O executável novo usa REM. |
| somaAte | 53 → 53 | 0 | Mesmo laço acumulador. |
| sort | 194 → 194 | 0 | Mesmas chamadas a minloc e mesmos acessos ao vetor. |

[SHA-256, palavras, endereços e saltos](../evidencias/compilacao/inventario.json)

### Busca

O fonte passa `busca(vet, 10, valor)`. O intermediário emite `(ARG, 10, _, _)` e o novo Assembly carrega 10 e grava na palavra lógica 1. No PC 60, a palavra muda de `0x44000001` para `0x4400000a`. No PC 73, a bancada lê os argumentos `[16, 1, 8]` no histórico e `[16, 10, 8]` no novo. Com o alvo no índice 4, a saída muda de 11 para 4. A discrepância está no executável histórico. O comportamento do compilador que o produziu permanece sem evidência de origem. [Assembly de busca](../assembly/busca.asm) · [Histórico](../evidencias/modelsim_programas/busca_outro_historico.log) · [Novo](../evidencias/modelsim_programas/busca_outro_novo.log)

### Fibonacci

No histórico, o PC 25 copia o primeiro resultado para t4 e o PC 39 o usa após outra chamada recursiva. Uma ativação interna reescreve t4. O fonte atual guarda os resultados em `primeiro` e `segundo`, nos endereços 17 e 18 do Assembly. Os dois slots e o parâmetro são salvos e restaurados ao redor de cada chamada, por isso os novos resultados 8 e 55 conferem para entradas 6 e 10. Em Fibonacci(10), o menor endereço de pilha passou de 135 para 117, pois cada recursão salva mais duas palavras.

Na sonda com `return fib(n - 1) + fib(n - 2)` os temporários continuam vivos em registradores e a saída volta a 3 para entrada 6. Preservar temporários vivos no ponto de CALL é a correção mínima generalizável. Usar locais no fonte atual já contorna o defeito específico. [Assembly de fib](../assembly/fib.asm) · [Sonda](../testes/sondas/fib_expressao.cm) · [Log da sonda](../evidencias/modelsim_programas/fib_expressao.log)

### Primos

O lexer reconhece `%` como MOD. A gramática o aceita em `mulop`, com precedência multiplicativa. O intermediário emite `(MOD, t0, n, d)`, o Assembly emite `rem t3 t0 t1` e a palavra `0x10300100` no PC 21 codifica opcode 4 e campos r3, r0 e r1. A 10E executou 15 REMs no limite 10 e 1.129 no limite 97, com resultados 4 e 25.

O executável histórico contém um auxiliar chamado com dividendo 3 e divisor 2. Sua subtração no PC 16 leva 1 − 2 a `0xffffffff`; a comparação é sem sinal e a sequência ímpar de subtrações de 2 não chega a zero. Limites 10 e 97 atingiram 12.000 instruções sem encerrar. Os artefatos históricos demonstram a estratégia antiga de divisibilidade. Não há registro que indique se o auxiliar foi escrito numa versão anterior do fonte ou introduzido no build que produziu o binário. O fonte disponível já usa o caminho REM da 10E e dispensa alteração da ULA. [Quádruplas](../evidencias/compilacao/primos.ir.txt) · [Assembly](../assembly/primos.asm) · [Histórico](../evidencias/modelsim_programas/primos_dez_historico.log) · [Novo](../evidencias/modelsim_programas/primos_noventa_sete_novo.log)

### Fatorial e Pascal

Como os binários são iguais, estas falhas persistem. Fatorial testa apenas `n == 1`; para zero, a primeira subtração gera `0xffffffff` e a recursão atinge um STORE de pilha em 18, onde há dados estáticos. A profundidade já chegou a 68 chamadas. Em 13!, a multiplicação excede 32 bits e o resultado publicado é o valor módulo 2³². Pascal usa o vetor 16–25; na 11ª linha um LOADI no PC 41 tenta ler o endereço 26, válido no bloco privado e fora do vetor. A guarda de domínio pertence ao programa. A guarda de pilha é uma adaptação de ABI, e os limites de palavra são uma restrição numérica. [Fatorial zero](../evidencias/modelsim_programas/fat_zero_novo.log) · [Fatorial 13](../evidencias/modelsim_programas/fat_treze_novo.log) · [Pascal 11](../evidencias/modelsim_programas/pascal_onze_novo.log)
