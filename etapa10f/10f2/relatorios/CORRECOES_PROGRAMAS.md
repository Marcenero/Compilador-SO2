# Correções dos programas C-

Os fontes de trabalho estão em `etapa10f/10f2/fontes/`. Busca, GCD, minmax, somaAte e sort são cópias byte a byte dos fontes da 10F.1. Fatorial, Fibonacci, Pascal, potência e primos receberam as alterações indispensáveis aos domínios ou às fronteiras numéricas.

| Programa | Alteração e verificação |
|---|---|
| busca | Conserva a busca linear, comprimento 10 e sentinela 11. Com duplicatas, devolve o primeiro índice que casa com o alvo. |
| fat | Base recursiva `n <= 1`. A rotina principal só chama fatorial se n ≤ 12. Para 13 e 32.767 a bancada exige uma saída de erro, zero chamadas e nenhuma multiplicação com overflow. |
| fib | Acrescenta uma guarda na rotina principal para n ≤ 16. Conserva a função recursiva e os locais `primeiro` e `segundo`, que o compilador salva e restaura no frame. A sonda de temporários vivos da 10F.1 continua como referência para o compilador. |
| gcd | Mantém Euclides por `u - (u/v)*v`. A base `v == 0` retorna antes de dividir. Quando há divisão, o produto do quociente por v é no máximo u. A bancada interrompe se encontrar DIV ou REM com divisor zero e conta as divisões em cada ensaio. |
| minmax | Mantém varredura do vetor e ordem mínimo, máximo. Casos repetidos, iguais, zero e extremos reproduzem essa ordem. |
| pascal | Rejeita zero e valores acima de dez antes de chamar `pascal`. O código de geração permanece com vetor de dez posições. Em entrada inválida o monitor exige zero chamadas e nenhum acesso por índice. |
| potencia | Mantém o laço de multiplicação para base ≥ 2. Trata expoente zero e bases 0 e 1 separadamente. Antes de multiplicar, exige resultado parcial ≤ `UINT32_MAX / base`. Se falhar, sai do laço publicando a sentinela. |
| primos | Limita o maior candidato a 128. Preserva o teste de divisibilidade por `%`, emitido como REM. As entradas zero e um passam pelo caminho normal e produzem zero. |
| somaAte | Mantém o acumulador iterativo. A entrada máxima foi exercitada com orçamento de bancada ampliado e a soma integral coube em 32 bits. |
| sort | Mantém o algoritmo de seleção e o repasse do vetor para minloc. As saídas comparadas incluem toda a multiplicidade dos elementos. |

## Verificação da guarda de potência

O fonte constrói 65.536 como 8.192 × 8, depois gera o máximo sem sinal com (65.536 − 1) × (65.536 + 1). Ambos os fatores e o produto cabem em 32 bits. O Assembly carrega os literais 8.192 e 8, usa aritmética de registradores, emite DIV e faz BGT antes do MULT do resultado. A verificação reconstituiu todas as instruções e conferiu que nenhum imediato foi truncado.

Os testes em torno do limite distinguem 2³¹ de 2³² e 1.625³ de 1.626³. Para os casos que seriam inválidos, o contador de overflow da ULA ficou em zero. A rejeição acontece antes da multiplicação que excederia a palavra, e a saída cabe nos oito dígitos. [Fonte](../fontes/potencia.cm) · [Assembly](../assembly/potencia.asm) · [Inventário](../evidencias/compilacao/inventario.json)

## Compatibilidade com o compilador atual

As guardas de entrada ficam em IF e ELSE. Os programas terminam pela queda natural de `main` até HALT. Nenhum fonte novo depende de retorno explícito de `main`, de relação usada como valor ou de chamadas recursivas em uma única expressão. Os executáveis foram montados no perfil padrão, com SP 155. [Auditoria da 10F.1](../../10f1/relatorios/AUDITORIA_COMPILADOR.md)
