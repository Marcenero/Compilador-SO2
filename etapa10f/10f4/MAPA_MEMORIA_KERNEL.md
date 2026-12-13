# Mapa de dados, contexto e pilha

| Endereços físicos | Ocupação no kernel |
|---|---|
| 0–15 | Área de passagem de argumentos do compilador. O kernel nominal usa o slot 0. |
| 16 | Global persistente `mascara`, com um bit por PID. |
| 17–26 | Vetor global persistente `ids[10]`, indexado pelo PID. Entradas de PIDs desmarcados são ignoradas. |
| 27 | Local `valor` de `quantidade`. |
| 28–31 | Parâmetro `total` e locais `pid`, `id`, `bit` de `selecionar`. |
| 32–37 | Parâmetro `pid` e locais `meta`, `contagem`, `dados`, `indice`, `endereco` de `apresentar`. |
| 38–39 | Locais `restantes` e `pid` de `retomar`. |
| 40–255 | Faixa disponível à pilha. O SP inicial é 255 e aponta a próxima posição livre. O kernel nominal chegou a SP 251, com quatro palavras de pilha. |
| 256–895 | Resultados em 10 buffers de 64 palavras. Leitura física pelo kernel. |
| 896–905 | Metadados de OUTPUT. Consultados com LOAD indireto. |
| 906–1.535 | Reserva física da 10E. |
| 1.536–4.095 | Blocos privados de 256 palavras dos PIDs 0 a 9. |

Os escalares e parâmetros têm posições fixas. Uma chamada salva os escalares e parâmetros vivos do frame e os temporários vivos quando necessário. A entrada de função comum salva RA. O vetor global fica na RAM estática. A ABI também admite vetores locais na pilha e usa FP para endereçá-los. A sonda recursiva da guarda exercita essa região. Os registradores t0–t2 são auxiliares, t3–t59 são temporários, t60 é FP, t61 é SP, t62 contém o valor retornado e t63 é RA.

A guarda exige `SP <= 255` e `SP >= ultimo_estatico + palavras_da_reserva` antes de cada reserva. No nominal, o limite estático é 39 e a pilha pode usar 216 palavras. Um frame que sozinho exceda o espaço disponível gera erro de compilação. Quando a profundidade dinâmica excede a faixa, a rotina privilegiada emite 65.538 em t62 e executa HALT após o OUT confirmado.

A publicação e a execução de usuário podem substituir todo o banco de registradores. Na retomada, o Assembly repõe SP e FP, estabelece RA com JAL e deixa a função `retomar` ler a sessão em 16–26. Durante a execução dos usuários, nenhuma informação de sessão depende dos frames abandonados. Novas entradas válidas redefinem a máscara na seleção seguinte.

[Mapa de símbolos e limite estático](compilacao/kernel.simbolos.json) · [Assembly com posições e reservas](compilacao/kernel.ligado.asm) · [Bancada de acessos físicos](testes/monitor_programas.vh)
