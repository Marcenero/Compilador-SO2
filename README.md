# Compilador C-Minus

Compilador para a linguagem C-Minus com análise léxica, sintática e semântica.

## Requisitos

- GCC (compilador C)
- Flex (analisador léxico)
- Bison (analisador sintático)
- GraphViz (opcional, para visualização da AST)

### Instalação no Windows

Você pode usar MinGW ou WSL:

**MinGW:**
```bash
# Instale o MinGW e adicione ao PATH
# Baixe em: https://sourceforge.net/projects/mingw/
```

**WSL (recomendado):**
```bash
sudo apt-get update
sudo apt-get install gcc flex bison make graphviz
```

### Instalação no Linux/Mac

```bash
# Ubuntu/Debian
sudo apt-get install gcc flex bison make graphviz

# Fedora
sudo dnf install gcc flex bison make graphviz

# Mac
brew install gcc flex bison make graphviz
```

## Compilação

Para compilar o compilador C-Minus:

```bash
make
```

Isso irá gerar o executável `cminus` (ou `cminus.exe` no Windows).

## Perfis definitivos do ProcessadorSO

~~~sh
./cminus --profile bios-so bios.cm
./cminus --profile kernel-so --kernel-link vetores.asm kernel.cm
./cminus --profile user-so programa.cm
~~~

| Perfil | Executável e contrato |
|---|---|
| `bios-so` | ROM de boot, com escalares e temporários em registradores e metadados de diagnóstico por PC. [ABI da BIOS](ABI_BIOS.md) |
| `kernel-so` | Kernel privilegiado ligado aos vetores da ABI do hardware. [Interface do kernel](etapa10f/10f4/INTERFACE_KERNEL_COMPILADOR.md) |
| `user-so` | Processo independente do PID, com memória lógica privada e encerramento por `SYSCALL 4`. [ABI de usuário](etapa10f/10f3/relatorios/ABI_DEFINITIVA.md) |

O diretório corrente recebe `ast.dot`, `codigo_intermediario.txt`, `assembly_customizado.txt` e `codigo_binario.txt`. O perfil `bios-so` também produz `bios.simbolos.json` e `bios.metadados.json`. Use um diretório de trabalho por compilação para conservar os artefatos de cada fonte.

### Compilação e teste no Windows

Com GCC do MinGW no PATH, os arquivos gerados pelo Flex e pelo Bison permitem compilar diretamente. A reprodução desses arquivos usa Flex 2.6.4 e Bison 3.8.2. A compilação nativa em Windows reproduz os finais de linha CRLF dos binários históricos.

~~~powershell
gcc -Wall -Wno-unused-function -o cminus.exe lex.yy.c cminus.tab.c parser_context.c code_generator.c geradorAssembly.c geradorBinario.c
gcc -Wall -I. -o montar_bios.exe testes/montar_bios.c geradorBinario.c
python -B testes/validar_bios.py cminus.exe montar_bios.exe --vetores ../ProcessadorSO_BIOS_C/software/kernel/vetores.asm --bios ../ProcessadorSO_BIOS_C/software/bios/bios.cm
~~~

## Perfis e opções históricos

Para programas de usuário destinados ao SO FPGA, a opção opt-in
`--so-exit` faz os retornos de `main` e o término normal de `main`
chegarem a um epílogo com `syscall 4`:

```bash
./cminus --profile user --so-exit programa.cm
```

Sem essa opção, a geração histórica permanece ativa. `--so-exit` exige
o perfil `user` (também padrão) ou `user-so` e pressupõe execução em modo usuário no SO;
os perfis `bios` e `kernel` ainda não geram código C-.

Para os dois processos da configuração de teste 6D.3, a opção experimental
`--data-slot p0` ou `--data-slot p1` seleciona regiões estáticas distintas
de argumentos, variáveis e pilha, por exemplo:

```bash
./cminus --profile user --so-exit --data-slot p0 programa.cm
```

Os slots permitem até oito argumentos e 56 palavras de variáveis; vetores
são rejeitados. Cada pilha tem 32 palavras e cresce para endereços menores.
Não há verificação dinâmica de estouro nem isolamento pelo hardware: o uso
dos slots só é seguro quando a profundidade das chamadas e os acessos dos
programas e do kernel forem verificados. Consulte
`etapa8b/etapa8b9/RELATORIO_ETAPA8B9.md` antes de integrar uma imagem.

### Analisar um arquivo

```bash
./cminus arquivo.cm
```

ou no Windows:

```bash
cminus.exe arquivo.cm
```

### Testar com entrada padrão

```bash
./cminus < arquivo.cm
```

ou interativamente:

```bash
./cminus
# Digite o código e pressione Ctrl+D (Linux/Mac) ou Ctrl+Z (Windows)
```

## Geração de Árvore Sintática Abstrata (AST)

O compilador gera automaticamente uma **AST simplificada** no formato GraphViz para visualização da estrutura do programa.

### Como funciona

Quando se compila um programa sem erros, o compilador gera:

1. **`ast.dot`** - Arquivo de descrição da árvore em formato GraphViz
2. A AST é exibida no terminal

### Gerando visualização gráfica

Após compilar o programa, converte-se o arquivo `ast.dot` em imagem:
```bash
# PNG
dot -Tpng ast.dot -o ast.png

# SVG (vetorial) - RECOMENDADO
dot -Tsvg ast.dot -o ast.svg
```

### Visualização online (sem instalar GraphViz)

Se não tiver GraphViz instalado:

1. Acesse: https://dreampuf.github.io/GraphVizOnline/
2. Abra o arquivo `ast.dot` gerado
3. Cole o conteúdo no site
4. Visualize e baixe a imagem

### Exemplo completo
```bash
# 1. Compile o programa
./cminus test.cm

# 2. Gere a visualização
dot -Tpng ast.dot -o ast.png

# 3. Abra a imagem
# Linux
xdg-open ast.png

# Mac
open ast.png

# Windows WSL
explorer.exe ast.png
```

## Testes

### Teste com arquivo de exemplo

```bash
make test
```

Este comando testa o compilador com o arquivo `test.cm`.

### Teste interativo

```bash
make test-stdin
```

### Teste com geração de AST
```bash
# Compile e gere a AST automaticamente
./cminus test.cm && dot -Tpng ast.dot -o ast.png && xdg-open ast.png
```

## Arquivos de Teste Incluídos

- `test.cm` - Programa correto (cálculo do MDC)
- `test_errors.cm` - Programa com erros semânticos para teste

### Testar com arquivo de erros

```bash
./cminus test_errors.cm
```

Este comando mostrará os erros semânticos detectados.

## Limpeza

Para remover os arquivos gerados:

```bash
make clean
```

Para remover **tudo** (incluindo arquivos AST):
```bash
make clean
rm -f ast.dot ast.png ast.svg ast.pdf
```

## Estrutura do Projeto

- `cminusLex.l` - Especificação do analisador léxico (Flex)
- `cminusSintSem.y` - Especificação do analisador sintático/semântico (Bison)
- `parser_context.h` - Contexto do parser
- `parser_context.c` - Implementação do contexto
- `Makefile` - Script de compilação
- `test.cm` - Arquivo de teste correto
- `test_errors.cm` - Arquivo de teste com erros

## Análises Implementadas

### Análise Léxica
- Reconhecimento de palavras-chave (if, else, while, return, int, void)
- Identificadores e números
- Operadores relacionais, aritméticos e de atribuição
- Comentários de linha (`//`) e bloco (`/* */`)

### Análise Sintática
- Declarações de variáveis e funções
- Expressões aritméticas e relacionais
- Estruturas de controle (if, if-else, while)
- Arrays e chamadas de função

### Análise Semântica
- Verificação de declaração de variáveis
- Verificação de tipos
- Detecção de redeclaração
- Verificação de uso correto de arrays
- Verificação de tipos em expressões e atribuições
- Escopo de variáveis (global e local)

### Geração de AST
- Árvore Sintática Abstrata simplificada
- Remoção de nós intermediários redundantes
- Visualização em formato GraphViz (DOT)
- Exportação para PNG e SVG 

## Exemplos de Uso

### Programa Correto

```c
/* Cálculo do MDC */
int gcd(int u, int v) {
    if (v == 0) return u;
    else return gcd(v, u - u / v * v);
}

int main(void) {
    int x;
    int y;
    x = 48;
    y = 18;
    return gcd(x, y);
}
```

Saída:
```
Análise sintática concluída com sucesso!
Análise semântica: Nenhum erro encontrado.

================================================================================
                      ÁRVORE SINTÁTICA ABSTRATA (AST)
================================================================================
Function: gcd
  Var: u
  Var: v
  IF
    =
      v
      0
    RETURN
      u
    RETURN
      gcd()
        -
          u
          *
            /
              u
              v
            v
Function: main
  Var: x
  Var: y
  =
    x
    48
  =
    y
    18
  RETURN
    gcd()
      x
      y
================================================================================

Arquivo GraphViz gerado: ast.dot
Para gerar a imagem, execute:
   dot -Tpng ast.dot -o ast.png
   dot -Tsvg ast.dot -o ast.svg (recomendado)
```

### Programa com Erros

```c
int main(void) {
    void x;      /* Erro: variável não pode ser void */
    z = 10;      /* Erro: z não declarado */
}
```

Saída:
```
Erro sintático linha 2: syntax error
Erro semântico linha 3: variável 'z' não declarada
```

## Ajuda

Para ver as opções do Makefile:

```bash
make help
```
