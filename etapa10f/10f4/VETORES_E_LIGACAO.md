# Vetores e ligação

| PC | Palavra ou operação | Destino e efeito |
|---:|---|---|
| 0 | `7c00002a` · JUMP | PC 42 repõe SP = 255 e FP = 0 e salta para `main` em 307. |
| 32 | `7c00002d` · JUMP | PC 45 repõe SP = 255 e FP = 0. O JAL em 47 chama `retomar` em 251. O salto em 48 volta a `main` após a confirmação da fase 8. |
| 40 | `4430004d` · LOADIM t3, 77 | Primeira instrução do tratador herdado de IRQ. Continua no ERET. |
| 41 | `9c000000` · ERET | Retorna de IRQ ou despacha após um encerramento intermediário. O hardware espera o contexto e a janela de código. |

Os destinos foram confirmados em `ProcessadorVerilog10E.v`. BOOTEND redireciona a 0, IRQ redireciona a 40, o encerramento intermediário a 41 e o último encerramento a 32. No catálogo, o registro de ID 0 aponta para a origem 128 no HD, com entrada lógica zero. A BIOS transfere essas palavras para a RAM de instruções privilegiada.

A ligação coloca o [prefixo Assembly](fontes/vetores.asm) antes do texto emitido pelo gerador C-. A montagem em duas passagens enumera os rótulos já na posição final. Assim, JUMP e JAL recebem alvos absolutos ligados e os branches usam `destino - (PC + 1)`. Os laços que voltam usam JUMP após branch adiante. Os intervalos 1–31 e 33–39 são preenchidos com NOP.

| Trecho | Palavras | Endereços |
|---|---:|---|
| Vetores e pontos de entrada Assembly | 49 | 0–48 |
| Emissão a partir do C-, incluindo epílogo e guarda | 279 | 49–327 |
| Kernel completo | 328 | 0–327 |
| Região de instruções livre | 696 | 328–1.023 |

O montador confere as posições 0, 32, 40 e 41 e limita a imagem a 1.024 palavras antes de gravar o binário. O teste de ligação também reconcilia os alvos simbólicos de JUMP, JAL e branches com as palavras resultantes. A rotina de guarda e os pontos de entrada aparecem no mapa junto com os rótulos das funções.

[Assembly emitido do C-](compilacao/kernel.compilado.asm) · [Assembly ligado](compilacao/kernel.ligado.asm) · [Binário](compilacao/kernelBin.txt) · [Mapa de símbolos e transferências](compilacao/kernel.simbolos.json)
