# Resultados da recompilação

Os dez programas foram compilados com a chamada padrão `cminus.exe <fonte.cm>`, equivalente ao perfil `user`, sem `--so-exit` e sem `--data-slot`. O GCC construiu o compilador atual a partir dos C existentes, incluindo os analisadores gerados. Cada compilação foi executada em um diretório temporário próprio. As palavras de código foram lidas como texto binário de 32 bits.

| Programa | Compilação | Palavras novas | SP inicial | Endereços diretos ativos | Vetor em dados |
|---|---|---:|---:|---|---|
| busca | OK | 89 | 155 | 0–2, 26–32 | 16–25 |
| fat | OK | 58 | 155 | 0, 16–18 | — |
| fib | OK | 98 | 155 | 0, 16–20 | — |
| gcd | OK | 74 | 155 | 0–1, 16–19 | — |
| minmax | OK | 91 | 155 | 0–1, 26–31 | 16–25 |
| pascal | OK | 103 | 155 | 0, 26–29 | 16–25 |
| potencia | OK | 66 | 155 | 0–1, 16–22 | — |
| primos | OK | 89 | 155 | 0, 16–20 | — |
| somaAte | OK | 53 | 155 | 0, 16–20 | — |
| sort | OK | 194 | 155 | 0–2, 26–38 | 16–25 |

Os endereços diretos são os operandos de LOAD e STORE. Os vetores usam endereçamento indireto. A memória efetivamente tocada, o piso da pilha e os limites observados por caso estão nos resultados ModelSim. [Resultados dos programas](RESULTADOS_TESTES_PROGRAMAS.md)

O verificador independente reconstruiu todas as palavras dos dez binários a partir de mnemônicos, registradores, imediatos e rótulos do Assembly. Conferiu tamanho, alvos e endereços diretos. Não encontrou truncamento de imediatos nos dez. Os logs incluem AST textual e tabela de símbolos; as quádruplas arquivadas permitem verificar a passagem entre fonte e Assembly. Os hashes completos do fonte, binário histórico, binário novo, Assembly e quádruplas, as opções, e os PCs e endereços exatos estão no inventário por programa. [Inventário](../evidencias/compilacao/inventario.json) · [Logs e intermediários](../evidencias/compilacao/) · [Assembly](../assembly/) · [Binários](../binarios/)

Os perfis `bios` e `kernel` foram rejeitados pelo despacho da CLI antes da análise, com mensagem de que a geração C- ainda não está implementada. `--data-slot p0` rejeitou o fonte de busca pelo uso de vetor. Os casos sem vetor com `--data-slot p0` e `p1`, e as duas sondas de `--so-exit`, compilaram e foram ao ModelSim. O literal 16.384 e a relação usada como valor também compilaram, mas o código resultante apresentou divergência funcional. [Auditoria](AUDITORIA_COMPILADOR.md)

### Reprodução

Da raiz do compilador, execute `python -B etapa10f/10f1/testes/recompilar.py` com GCC no PATH. As opções `--gcc` e `--saida` permitem indicar outro GCC ou outro destino. O script compila o backend em TEMP e cria uma pasta isolada por fonte. [Script](../testes/recompilar.py)
