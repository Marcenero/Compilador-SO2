# Etapa 8A — gerador binário C-

## Escopo e arquivos

O gerador reconhece as cinco instruções de sistema confirmadas no RTL informado. O compilador está em `C:\Users\ohnom\OneDrive\Desktop\ProjetoCompiladoresAtualizado`; o hardware de referência está em `C:\Users\ohnom\OneDrive\Desktop\Unifesp\Lab. CD\FPGA`. O checkout estava em `main`, commit `898cc73`, com alterações pré-existentes, incluindo o gerador não rastreado. Cópias anteriores do gerador estão em `etapa8a_auditoria/geradorBinario.original.c` e `.h`.

- `geradorBinario.c`: cinco opcodes, validação de aridade e de valores decimais sem sinal de 26 bits, sem alterações dos opcodes anteriores. Para estas instruções, mais de oito tokens também é erro. Os códigos 40, 41 e 43 não foram atribuídos.
- `code_generator.c`: correção independente para GCC 8.1: instruções vazias após os rótulos `case CONSTK:` e `case WHILEK:` permitem declarações seguintes. Não foi alterada a lógica.
- `etapa8a_auditoria/bios_referencia.asm`, `bios_referencia.bin.txt`, `testar_etapa8a.py`, `resultados_testes.json`: referência, resultado e testes reproduzíveis.
- Este relatório substitui o diagnóstico preliminar de RTL indisponível.

## ISA confirmada

As palavras têm opcode nos bits [31:26]. A sintaxe nova aceita apenas números decimais de 0 a 67.108.863 nos operandos; não aceita labels. Os campos sem operando são emitidos zerados.

| Assembly | Opcode | Bits [25:0] e comportamento |
|---|---:|---|
| `syscall N` | 38 | Imediato de 26 bits; o controle de encerramento compara com 4. Somente `syscall 4` em modo usuário provoca o trap de encerramento implementado. Outros códigos não têm serviço geral implementado no RTL atual. |
| `eret` | 39 | Sem operando; bits zerados pelo montador. O RTL verifica o opcode e só retorna no tratador de interrupção em modo kernel, com instrução válida e sem stall; o contexto pode impor espera. |
| `bootend` | 42 | Sem operando; bits zerados pelo montador. O processador verifica o opcode em modo boot. |
| `bootload N` | 44 | Identificador de 26 bits, comparado exatamente com `ID_BOOT` durante o modo boot. |
| `iniciar_usuario N` | 45 | Endereço de 26 bits estendido com zeros para o PC; permitido pelo caminho de controle em kernel após boot concluído e sem as condições de bloqueio indicadas no RTL. |

Fontes: `UnidadeDeControle/unidadeDeControle.v` linhas 14–21 e default; `ProcessadorMIPS/ProcessadorVerilog.v` linhas 216–221, 295–300, 357–382 e 567–571; `ControleEncerramentoVerilog/controleEncerramento.v` linhas 39–70; `BIOSVerilog/BiosROM.v`; `ControladorBootVerilog/ControladorBoot.v` e `CarregadorProgramasVerilog/carregadorProgramas.v`. Os opcodes antigos 0–37 correspondem aos casos homônimos da unidade de controle. Não se afirma equivalência funcional completa de todas as instruções antigas.

## Comparação com a ROM da BIOS

O wrapper da Etapa 7 fixa `PROGRAMA_BOOT=0`, repassado como `ID_BOOT`; o parâmetro padrão isolado da ROM é 4. Para a configuração da Etapa 7, comparação literal de cada palavra:

| PC | Instrução | Gerador e ROM, 32 bits | Resultado |
|---:|---|---|---|
| 0 | `nop` | `10001000000000000000000000000000` | Igual |
| 1 | `loadIM t5 7` | `01000100010100000000000000000111` | Igual |
| 2 | `bootload 0` | `10110000000000000000000000000000` | Igual |
| 3 | `loadIM t5 0` | `01000100010100000000000000000000` | Igual |
| 4 | `bootend` | `10101000000000000000000000000000` | Igual |

A ROM representa `loadIM` com uma concatenação de 20 bits após o registrador, mas a unidade de controle seleciona a extensão de 14 bits; os seis bits intermediários do gerador são zero. Assim, os valores usados coincidem integralmente. A imagem não foi instalada na ROM nem testada como substituta funcional.

## Testes executados

Com GCC MinGW 8.1.0, após a correção de sintaxe, `python etapa8a_auditoria/testar_etapa8a.py` compila em diretório temporário o compilador original com cópia anterior do gerador, o compilador atual e um driver do montador. Executado com sucesso após a alteração final. Resultados detalhados em `resultados_testes.json`.

| ID | Resultado |
|---|---|
| T8A-01 | PASSOU — reconhecimento e opcodes das cinco instruções. |
| T8A-02 | PASSOU — cinco palavras iguais às concatenações da ROM com ID_BOOT=0. |
| T8A-03 | PASSOU — syscall 0, 4 e 67108863; valores inválidos, ausência e excesso de operandos rejeitados. |
| T8A-04 | PASSOU — eret e bootend sem operandos e rejeição de operando extra. |
| T8A-05 | PASSOU — bootload e iniciar_usuario nos limites e rejeição de números negativos, acima do limite, overflow, texto e operandos extras. |
| T8A-06 | PASSOU — mnemônico desconhecido rejeitado. |
| T8A-07 | PASSOU — os dez arquivos `algoritmos/*.cm` compilaram com saída zero e seus binários antes e depois são idênticos byte a byte. Isso verifica geração, não execução na FPGA. |
| T8A-08 | PASSOU — build com GCC e execução dos exemplos e do driver. O alvo `make test` não foi executado: `make` não está no PATH e o `test.cm` esperado está ausente. |

Foram executados 35 casos dirigidos de instruções e erros, além da comparação da BIOS e dos dez exemplos. A base de comparação usa o mesmo `code_generator.c` com a correção sintática e a cópia anterior do gerador. A correção GCC é documentada separadamente; não existe comparação executável antes dela neste ambiente.

## Limitações e prontidão

O RTL não implementa serviços genéricos para todos os valores de syscall; apenas o código 4 é tratado como encerramento. Os bits inferiores de ERET e BOOTEND são ignorados na decodificação, mas o montador emite zero. Instruções novas aceitam apenas operandos numéricos, não labels. Como no gerador anterior, uma falha durante a segunda passagem pode deixar um arquivo de saída parcial; o código de saída deve ser verificado. Os imediatos antigos permanecem com suas validações históricas, incluindo mascaramento em alguns formatos e rejeição de offsets negativos em branches. Nada disso foi corrigido nesta etapa.

Não houve alteração de Verilog, BIOS, kernel, QSF, SDC, `.mem`, testbenches históricos, posicionamento de instruções, nem da lógica de `input()`, `output()` ou HALT. O gerador está pronto para receber Assembly privilegiado com a sintaxe e as limitações descritas. Recomenda-se iniciar o planejamento da Etapa 8B, tratando separadamente perfis, prólogo e integração da imagem à ROM; esta validação não comprova boot ou execução física da BIOS gerada.
