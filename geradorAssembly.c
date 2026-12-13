#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <inttypes.h>
#include <errno.h>
#include "parser_context.h"
#include "geradorAssembly.h"
#include "kernel_intrinsecos.h"
#include "bios_intrinsecos.h"

/* Pilha simples para guardar ARG antes de CALL */
static char pilhaArgs[MAX_ARGS][MAX_CAMPO];
static int topoArgs = 0;

/* @n é temporário virtual. $n é registrador físico em operando interno. */
typedef struct { int inicio, fim, reg; } IntervaloTemp;
static char nomesRegs[64][4];
static uint64_t vivosNaChamada;

static int idTemp(const char *campo) {
    return campo[0] == '@' ? atoi(campo + 1) : -1;
}

static char *campoTemp(Quadrupla *q, int i) {
    return i == 0 ? q->res : i == 1 ? q->arg1 : q->arg2;
}

static const char *operandoAsm(const char *valor) {
    return valor[0] == '$' ? nomesRegs[atoi(valor + 1)] : valor;
}

static IntervaloTemp *alocarTemporarios(Quadrupla *quadras, int n, int *total,
                                      int primeiro, int ultimo) {
    int max = -1;
    for (int i = 0; i < n; ++i)
        for (int j = 0; j < 3; ++j) {
            int id = idTemp(campoTemp(&quadras[i], j));
            if (id > max) max = id;
        }
    *total = max + 1;
    IntervaloTemp *temps = calloc((size_t)max + 2, sizeof(*temps));
    if (!temps) {
        fprintf(stderr, "ERRO ASSEMBLY: memoria insuficiente para temporarios.\n");
        return NULL;
    }
    for (int id = 0; id <= max; ++id)
        temps[id].inicio = -1;
    for (int i = 0; i < n; ++i)
        for (int j = 0; j < 3; ++j) {
            int id = idTemp(campoTemp(&quadras[i], j));
            if (id < 0) continue;
            if (temps[id].inicio < 0) temps[id].inicio = i;
            temps[id].fim = i;
        }
    int ocupados[64];
    for (int r = 0; r < 64; ++r) {
        ocupados[r] = -1;
        snprintf(nomesRegs[r], sizeof(nomesRegs[r]), "t%d", r);
    }
    for (int i = 0; i < n; ++i)
        for (int j = 0; j < 3; ++j) {
            int id = idTemp(campoTemp(&quadras[i], j));
            if (id < 0 || temps[id].reg) continue;
            int r = primeiro;
            while (r <= ultimo && ocupados[r] >= i) ++r;
            if (r > ultimo) {
                fprintf(stderr, "ERRO ASSEMBLY: temporarios simultaneos excedem os registradores.\n");
                free(temps);
                return NULL;
            }
            temps[id].reg = r;
            ocupados[r] = temps[id].fim;
        }
    return temps;
}

/* Contexto do parser usado para consultar a tabela de símbolos */
static ParserContext *ctxAssembly = NULL;

/* Função auxiliar para buscar símbolos */
static Simbolo *buscarSimboloVisivelAssembly(const char *nome);

/* Escopo atual usado para diferenciar variáveis de funções diferentes */
static char escopoAtual[MAX_CAMPO] = "global";

/* Conta os parâmetros da função atual */
static int contadorParametrosFuncao = 0;

static int palavrasVetoresLocais;
static int usaGuardaPilha;
static int maiorEstatico;
/* O lexer C- não aceita '_' em identificadores; labels gerados usam L<número>. */
static int habilitarSaidaSO = 0;
static const char *labelSaidaMain;
static const char *labelFalhaPilha;
static int contarVetoresLocais(const char *funcao, int alocar);
static void carregarLiteral(FILE *saida, const char *reg, const char *literal);
static void traduzirBios(FILE *saida, Quadrupla q, int ultimo_reg);

/* Função principal */
int gerarAssemblyCustomizado(const char *arqEntrada, const char *arqSaida, ParserContext *ctx) {
    return gerarAssemblyCustomizadoModo(arqEntrada, arqSaida, ctx, 0);
}

static int copiarLigacaoKernel(FILE *saida, const char *caminho) {
    FILE *ligacao = fopen(caminho, "r");
    if (!ligacao) {
        fprintf(stderr, "ERRO ASSEMBLY: nao foi possivel abrir a ligacao %s.\n", caminho);
        return 0;
    }
    int c;
    while ((c = fgetc(ligacao)) != EOF && fputc(c, saida) != EOF) {}
    int ok = !ferror(ligacao) && !ferror(saida);
    fclose(ligacao);
    return ok && fprintf(saida, "\n# inicio do codigo C-\n") >= 0;
}

int gerarAssemblyCustomizadoModo(const char *arqEntrada, const char *arqSaida, ParserContext *ctx, int so_exit) {
    //arqEntrada = "codigo_intermediario.txt"
    FILE *entrada = fopen(arqEntrada, "r");
    //arqSaida = "assembly_customizado.txt"
    FILE *saida;

    char linha[MAX_LINHA];
    Quadrupla q;

    if (ctx == NULL) {
        fprintf(stderr, "Erro: contexto do parser nulo no gerador assembly.\n");
        return 1;
    }

    ctxAssembly = ctx;
    habilitarSaidaSO = so_exit != 0 || ctx->perfilSO;
    labelSaidaMain = ctx->ligacaoKernel ? "_kernel_fim" : "_so_exit_main";
    labelFalhaPilha = ctx->ligacaoKernel ? "_kernel_pilha_sem_espaco" : "_so_pilha_sem_espaco";
    usaGuardaPilha = 0;
    maiorEstatico = ctx->proxVar - 1;
    int fimArgs = ctx->baseArgs + ctx->maxArgs - 1;
    if (fimArgs > maiorEstatico) maiorEstatico = fimArgs;

    topoArgs = 0;
    strcpy(escopoAtual, "global");
    palavrasVetoresLocais = 0;

    if (entrada == NULL) {
        fprintf(stderr, "Erro: nao foi possivel abrir %s\n", arqEntrada);
        return 1;
    }

    saida = fopen(arqSaida, "w");
    if (saida == NULL) {
        fprintf(stderr, "Erro: nao foi possivel criar %s\n", arqSaida);
        fclose(entrada);
        return 1;
    }

    if (ctx->perfilBios) {
        fprintf(saida, "# bios-so: escalares em registradores\nnop\n");
    } else {
        fprintf(saida, "# dados estaticos: ultimo=%d argumentos=%d..%d\n",
                maiorEstatico, ctx->baseArgs, fimArgs);
    }
    if (ctx->ligacaoKernel) {
        if (!copiarLigacaoKernel(saida, ctx->ligacaoKernel))
            ctx->has_errors = 1;
    } else if (!ctx->perfilBios) {
        fprintf(saida, "loadIM %s %d\njump main\n", REG_SP, ctx->topoPilha);
    }

    int n = 0, capacidade = 0;
    Quadrupla *quadras = NULL;
    while (!ctx->has_errors && fgets(linha, sizeof(linha), entrada)) {
        int lida = !strchr(linha, '\n') && !feof(entrada) ? -1 : lerQuadrupla(linha, &q);
        if (lida < 0) {
            fprintf(stderr, "ERRO ASSEMBLY: quadrupla invalida.\n");
            ctx->has_errors = 1;
        } else if (lida) {
            if (capacidade == n) {
                int novoLimite = capacidade ? capacidade * 2 : 128;
                Quadrupla *novo = realloc(quadras, (size_t)novoLimite * sizeof(*novo));
                if (!novo) {
                    fprintf(stderr, "ERRO ASSEMBLY: memoria insuficiente para quadruplas.\n");
                    ctx->has_errors = 1;
                    break;
                }
                quadras = novo;
                capacidade = novoLimite;
            }
            quadras[n++] = q;
        }
    }

    int total = 0;
    int primeiro_temp = ctx->perfilBios ? ctx->proxVar : TEMP_OFFSET;
    int ultimo_temp = ctx->perfilBios ? BIOS_ULTIMO_REG : TEMP_LIMITE_NORMAL;
    IntervaloTemp *temps = ctx->has_errors ? NULL :
        alocarTemporarios(quadras, n, &total, primeiro_temp, ultimo_temp);
    if (!temps) ctx->has_errors = 1;
    int ultimo_reg = primeiro_temp - 1;
    if (temps && ctx->perfilBios) {
        for (int t = 0; t < total; ++t)
            if (temps[t].reg > ultimo_reg)
                ultimo_reg = temps[t].reg;
    }
    for (int i = 0; i < n && !ctx->has_errors; ++i) {
        q = quadras[i];
        vivosNaChamada = 0;
        if (!ctx->perfilBios && strcmp(q.op, "CALL") == 0)
            for (int t = 0; t < total; ++t)
                if (temps[t].inicio >= 0 && temps[t].inicio < i && temps[t].fim > i)
                    vivosNaChamada |= UINT64_C(1) << temps[t].reg;
        for (int j = 0; j < 3; ++j) {
            char *campo = campoTemp(&q, j);
            int id = idTemp(campo);
            if (id >= 0) snprintf(campo, MAX_CAMPO, "$%d", temps[id].reg);
            if (ctx->perfilBios && campo[0] == '%')
                snprintf(campo, MAX_CAMPO, "$%d", BIOS_PRIMEIRO_LOCAL + atoi(campo + 1));
        }
        if (ctx->perfilBios)
            traduzirBios(saida, q, ultimo_reg);
        else
            traduzirQuadrupla(saida, q);
    }
    free(temps);
    free(quadras);
    if (usaGuardaPilha) {
        fprintf(saida, "%s:\n", labelFalhaPilha);
        carregarLiteral(saida, REG_RET, "65538");
        fprintf(saida, "out %s\n%s\n", REG_RET, ctx->ligacaoKernel ? "halt" : "syscall 4");
    }

    int erro = ferror(entrada) || ferror(saida);
    fclose(entrada);
    erro |= fclose(saida) != 0;
    if (erro)
        fprintf(stderr, "ERRO ASSEMBLY: falha de leitura ou escrita.\n");
    if (erro || ctx->has_errors)
        return 1;

    printf("Código Assembly gerado com sucesso: %s\n", arqSaida);

    return 0;
}

/* Funções auxiliares */
void trim(char *s) { //Função para remover espaços, tabs e quebras de linha
    int inicio = 0;
    int fim;

    if (s == NULL) return;

    while (isspace((unsigned char)s[inicio])) {
        inicio++;
    }

    if (inicio > 0) { //Desloca string para a esquerda, removendo os espaços iniciais
        memmove(s, s + inicio, strlen(s + inicio) + 1);
    }

    fim = (int)strlen(s) - 1;

    while (fim >= 0 && isspace((unsigned char)s[fim])) {
        s[fim] = '\0';
        fim--;
    }
}

int campoVazio(const char *s) { //Função para verificar se um campo está vazio ou se é "_"
    return s == NULL || strlen(s) == 0 || strcmp(s, "_") == 0;
}

int ehNumero(const char *s) { //Função para verificar se string representa um número inteiro
    int i = 0;

    if (s == NULL || strlen(s) == 0) {
        return 0;
    }

    if (s[0] == '-') {
        i = 1;
    }

    if (s[i] == '\0') {
        return 0;
    }

    for (; s[i] != '\0'; i++) {
        if (!isdigit((unsigned char)s[i])) {
            return 0;
        }
    }

    return 1;
}

void paraMinusculo(char *s) { //Função para converter string para minúsculo
    int i;

    for (i = 0; s[i] != '\0'; i++) {
        s[i] = (char)tolower((unsigned char)s[i]);
    }
}

void empilharArg(const char *valor) { //Função para guardar argumentos na pilha de argumentos
    if (topoArgs >= MAX_ARGS) {
        fprintf(stderr, "ERRO ASSEMBLY: pilha de argumentos cheia.\n");
        ctxAssembly->has_errors = 1;
        return;
    }

    strcpy(pilhaArgs[topoArgs], valor);
    topoArgs++;
}

const char* pegarArg(int indice) { //Função para pegar argumentos salvos na pilha
    if (indice < 0 || indice >= topoArgs) {
        return "_";
    }

    return pilhaArgs[indice];
}

void limparArgs(void) { //Função para limpar a pilha de argumentos após chamada de função
    topoArgs = 0;
}

int lerQuadrupla(const char *linhaOriginal, Quadrupla *q) {
    char linha[MAX_LINHA];
    char *token;

    strcpy(linha, linhaOriginal);
    trim(linha);

    //Só processa linhas que começam com '('
    if (linha[0] != '(') {
        return 0;
    }

    //Desloca a string uma posição para a esquerda, removendo o primeiro caractere
    memmove(linha, linha + 1, strlen(linha));

    //Remove ')' final, se existir
    char *fecha = strrchr(linha, ')');
    if (!fecha || fecha[1] != '\0')
        return -1;
    *fecha = '\0';
    char *campos[] = {q->op, q->res, q->arg1, q->arg2};
    token = strtok(linha, ",");
    for (int i = 0; i < 4; ++i) {
        if (!token)
            return -1;
        trim(token);
        if (!*token || strlen(token) >= MAX_CAMPO)
            return -1;
        strcpy(campos[i], token);
        token = strtok(NULL, ",");
    }
    if (token)
        return -1;

    return 1;
}

/* Operações de pilha */
void pushRA(FILE *saida) { //Salva valor de RA na pilha
    emitirFormato4(saida, "storeI", REG_RA, REG_SP);
    emitirFormato2(saida, "subi", REG_SP, REG_SP, "1");
}

void popRA(FILE *saida) { //Restaura valor de RA da pilha
    emitirFormato2(saida, "addi", REG_SP, REG_SP, "1");
    emitirFormato4(saida, "loadI", REG_RA, REG_SP);
}

void pushRegistrador(FILE *saida, const char *reg) { //Salva valor de registrador na pilha
    emitirFormato4(saida, "storeI", reg, REG_SP);
    emitirFormato2(saida, "subi", REG_SP, REG_SP, "1");
}

void popRegistrador(FILE *saida, const char *reg) { //Restaura valor de registrador da pilha
    emitirFormato2(saida, "addi", REG_SP, REG_SP, "1");
    emitirFormato4(saida, "loadI", reg, REG_SP);
}

/* Tratamento de recursão */
static int simboloPertenceAoFrameAtual(Simbolo *s) { //Verifica se um símbolo pertence ao escopo atual e se deve ser salvo no frame
    if (s == NULL) return 0;

    return strcmp(s->escopo_nome, escopoAtual) == 0 &&
            (strcmp(s->categoria_nome, "PARAM") == 0 ||
            strcmp(s->categoria_nome, "PARAM_ARRAY") == 0 ||
            strcmp(s->categoria_nome, "VAR_LOCAL") == 0 ||
            strcmp(s->categoria_nome, "LOCAL") == 0 ||
            strcmp(s->categoria_nome, "LOCAL_ARRAY") == 0);
}

static int coletarSimbolosFrameAtual(Simbolo **vetor, int max) { //Percorre a tabela de símbolos e coleta variáveis/parâmetros do frame atual
    int n = 0;
    Escopo *e;

    if (ctxAssembly == NULL) {
        return 0;
    }

    e = ctxAssembly->lista_escopos;

    while (e != NULL) {
        Simbolo *s = e->simbolos;

        while (s != NULL) {
            if (simboloPertenceAoFrameAtual(s) && n < max) {
                vetor[n++] = s;
            }

            s = s->prox;
        }

        e = e->next_all;
    }

    return n;
}

static int palavrasSalvas(void) {
    Simbolo *simbolos[MAX_SIMBOLOS];
    int n = coletarSimbolosFrameAtual(simbolos, MAX_SIMBOLOS);
    int palavras = 0;
    for (int i = 0; i < n; ++i)
        palavras += simbolos[i]->tamanho_mem;
    for (int r = TEMP_OFFSET; r <= TEMP_LIMITE_NORMAL; ++r)
        palavras += (vivosNaChamada & (UINT64_C(1) << r)) != 0;
    return palavras;
}

static int cabeReserva(int tamanho) {
    if (tamanho <= ctxAssembly->topoPilha - maiorEstatico)
        return 1;
    fprintf(stderr, "ERRO ASSEMBLY: frame minimo de %s requer %d palavras; disponiveis %d.\n",
            escopoAtual, tamanho, ctxAssembly->topoPilha - maiorEstatico);
    ctxAssembly->has_errors = 1;
    return 0;
}

static void reservarPilha(FILE *saida, const char *tipo, int palavras) {
    fprintf(saida, "# reserva %s %s palavras=%d\n", tipo, escopoAtual, palavras);
    if (!palavras || (!ctxAssembly->perfilSO && !ctxAssembly->ligacaoKernel))
        return;
    usaGuardaPilha = 1;
    /* SP guarda a próxima posição livre. Checar antes de subtrair evita
     * que um SP insuficiente passe por wraparound sem sinal. */
    fprintf(saida, "loadIM %s 255\nbgt %s %s %s\n", REG_AUX1, REG_SP, REG_AUX1, labelFalhaPilha);
    fprintf(saida, "loadIM %s %d\nblt %s %s %s\n",
            REG_AUX1, maiorEstatico + palavras, REG_SP, REG_AUX1, labelFalhaPilha);
}

static int palavrasEntrada(const char *nome, int vetores) {
    return (strcmp(nome, "main") != 0) + (vetores ? vetores + 1 : 0);
}

void salvarFrameAtual(FILE *saida) { //Função para salvar na pilha as variáveis e parâmetros do escopo atual
    Simbolo *simbolos[MAX_SIMBOLOS];
    int n;
    int i;

    n = coletarSimbolosFrameAtual(simbolos, MAX_SIMBOLOS);

    //Para cada símbolo, verifica o tamanho em memória
    /*Para cada posição de memória desse símbolo:
    *   - Calcula o endereço
    *   - Faz load para carregar o valor
    *   - Empilha esse valor
    */
    for (i = 0; i < n; i++) {
        int desloc;

        for (desloc = 0; desloc < simbolos[i]->tamanho_mem; desloc++) {
            char endereco[MAX_CAMPO];

            sprintf(endereco, "%d", simbolos[i]->endereco + desloc);

            emitirFormato4(saida, "load", REG_AUX1, endereco);
            pushRegistrador(saida, REG_AUX1);
        }
    }
}

void restaurarFrameAtual(FILE *saida) { //Função para restaurar da pilha as variáveis locais e parâmetros do escopo atual
    /*
    *   1) Coleta os mesmos símbolos do escopo atual
    *   2) Percorre na ordem inversa
    *   3) Desempilha os valores
    *   4) Grava cada valor de volta no endereço original
    */
    Simbolo *simbolos[MAX_SIMBOLOS];
    int n;
    int i;

    n = coletarSimbolosFrameAtual(simbolos, MAX_SIMBOLOS);

    for (i = n - 1; i >= 0; i--) {
        int desloc;

        for (desloc = simbolos[i]->tamanho_mem - 1; desloc >= 0; desloc--) {
            char endereco[MAX_CAMPO];

            sprintf(endereco, "%d", simbolos[i]->endereco + desloc);

            popRegistrador(saida, REG_AUX1);
            emitirFormato4(saida, "store", REG_AUX1, endereco);
        }
    }
}

/* Tratamento de arrays */
int ehArraySimbolo(const char *nome) { //Função para verificar se um símbolo no escopo atual representa um array
    Simbolo *s = buscarSimboloVisivelAssembly(nome);

    return s != NULL && s->eh_array;
}

void carregarEnderecoSimbolo(FILE *saida, const char *nome, const char *registradorDestino) {
    Simbolo *s = buscarSimboloVisivelAssembly(nome);
    if (s && s->deslocPilha >= 0) {
        fprintf(saida, "addi %s %s %d\n", operandoAsm(registradorDestino), REG_FP, s->deslocPilha);
        return;
    }
    char endereco[MAX_CAMPO];

    enderecoSimboloComoString(nome, endereco);
    emitirFormato2(saida, "loadIM", registradorDestino, "_", endereco);
}

int ehParametroArray(const char *nome) { //Verifica se um símbolo visível no escopo atual representa um array
    Simbolo *s = buscarSimboloVisivelAssembly(nome);

    return s != NULL && strcmp(s->categoria_nome, "PARAM_ARRAY") == 0;
}

void carregarBaseArray(FILE *saida, const char *nomeArray, const char *regBase) { //Carrega a base de um array
    if (ehParametroArray(nomeArray)) { //Carrega o endereço recebido
        carregarOperando(saida, nomeArray, regBase);
    }
    else { //Carrega o endereço do próprio símbolo
        carregarEnderecoSimbolo(saida, nomeArray, regBase);
    }
}

void carregarIndiceArray(FILE *saida, const char *indice, const char *regIndice) { //Carrega o índice que será dado para acessar uma posição do array
    carregarOperando(saida, indice, regIndice);
}

/* Emissão de assembly customizado */
void emitirFormato1(FILE *saida, const char *op, const char *rd, const char *rs, const char *rt) { //op rd rs rt
    fprintf(saida, "%s %s %s %s\n", op, operandoAsm(rd), operandoAsm(rs), operandoAsm(rt));
}

void emitirFormato2(FILE *saida, const char *op, const char *rd, const char *rs, const char *im) { //Operações com imediato e load e store I e D
    if (campoVazio(rs)) {
        fprintf(saida, "%s %s %s\n", op, operandoAsm(rd), im);
    } 
    else if (campoVazio(im)) {
        fprintf(saida, "%s %s %s\n", op, operandoAsm(rd), operandoAsm(rs));
    } 
    else {
        fprintf(saida, "%s %s %s %s\n", op, operandoAsm(rd), operandoAsm(rs), im);
    }
}

void emitirFormato3(FILE *saida, const char *op, const char *rs, const char *rt, const char *labelOuIm) { //Branches
    fprintf(saida, "%s %s %s %s\n", op, operandoAsm(rs), operandoAsm(rt), labelOuIm);
}

void emitirFormato4(FILE *saida, const char *op, const char *reg, const char *enderecoOuPorta) { //Memória ou E/S
    if (campoVazio(enderecoOuPorta)) {
        fprintf(saida, "%s %s\n", op, operandoAsm(reg));
    } 
    else {
        fprintf(saida, "%s %s %s\n", op, operandoAsm(reg), enderecoOuPorta);
    }
}

void emitirFormato5(FILE *saida, const char *op, const char *im) { //Salto ou sem operando
    if (campoVazio(im)) {
        fprintf(saida, "%s\n", op);
    } 
    else {
        fprintf(saida, "%s %s\n", op, im);
    }
}

int ehSimboloMemoria(const char *nome) { //Verifica se um nome corresponde a uma variável/parâmetro/array registrado na tabela de símbolos
    return buscarSimboloVisivelAssembly(nome) != NULL;
}

void enderecoSimboloComoString(const char *nome, char *endereco) { //Busca o endereço de um símbolo visível e converte esse endereço para string
    Simbolo *s = buscarSimboloVisivelAssembly(nome);

    if (s != NULL && s->endereco >= 0) {
        sprintf(endereco, "%d", s->endereco);
    }
    else {
        strcpy(endereco, "-1");
    }
}

static void carregarLiteral(FILE *saida, const char *reg, const char *literal) {
    errno = 0;
    unsigned long long parsed = strtoull(literal, NULL, 10);
    if (*literal == '-' || errno == ERANGE || parsed > UINT32_MAX) {
        fprintf(stderr, "ERRO ASSEMBLY: literal fora do intervalo: %s.\n", literal);
        ctxAssembly->has_errors = 1;
        return;
    }
    uint32_t valor = (uint32_t)parsed;
    reg = operandoAsm(reg);
    /* Dígitos em base 2^13: o multiplicador também cabe no imediato de 14 bits. */
    int shift = valor >> 26 ? 26 : valor > 16383 ? 13 : 0;
    fprintf(saida, "loadIM %s %" PRIu32 "\n", reg, valor >> shift);
    for (shift -= 13; shift >= 0; shift -= 13) {
        fprintf(saida, "multi %s %s 8192\n", reg, reg);
        uint32_t digito = (valor >> shift) & 8191;
        if (digito)
            fprintf(saida, "ori %s %s %" PRIu32 "\n", reg, reg, digito);
    }
}

static const char *operandoBios(FILE *saida, const char *valor, const char *auxiliar) {
    if (valor[0] == '$')
        return valor;
    carregarLiteral(saida, auxiliar, valor);
    return auxiliar;
}

static void traduzirChamadaBios(FILE *saida, Quadrupla q, int ultimo_reg) {
    const IntrinsecoBios *intrinseco = buscarIntrinsecoBios(q.arg1);
    if (!intrinseco || topoArgs != intrinseco->argumentos) {
        fprintf(stderr, "ERRO ASSEMBLY bios-so: chamada invalida: %s.\n", q.arg1);
        ctxAssembly->has_errors = 1;
        return;
    }
    const char *op = intrinseco->instrucao;
    if (strcmp(op, "bootload") == 0) {
        for (int r = 0; r <= ultimo_reg; ++r)
            carregarLiteral(saida, nomesRegs[r], "0");
        fprintf(saida, "bootload %s\n", pegarArg(0));
    } else if (strcmp(op, "bootend") == 0) {
        fprintf(saida, "bootend\n");
    } else if (strcmp(op, "halt") == 0) {
        fprintf(saida, "halt 0 %s\n", pegarArg(0));
    } else {
        const char *rd = campoVazio(q.res) ? REG_AUX3 : q.res;
        const char *rs = operandoBios(saida, pegarArg(0), REG_AUX1);
        if (intrinseco->argumentos == 1) {
            emitirFormato2(saida, op, rd, rs, "_");
        } else {
            const char *rt = operandoBios(saida, pegarArg(1), REG_AUX2);
            emitirFormato1(saida, op, rd, rs, rt);
        }
    }
    limparArgs();
}

static void traduzirBios(FILE *saida, Quadrupla q, int ultimo_reg) {
    if (strcmp(q.op, "FUNC") == 0) {
        fprintf(saida, "%s:\n", q.arg1);
    } else if (strcmp(q.op, "LOCAL") == 0) {
        return;
    } else if (strcmp(q.op, "LABEL") == 0) {
        fprintf(saida, "%s:\n", q.res);
    } else if (strcmp(q.op, "GOTO") == 0) {
        emitirFormato5(saida, "jump", q.res);
    } else if (strcmp(q.op, "RETURN") == 0 || strcmp(q.op, "END_FUNC") == 0) {
        fprintf(saida, "halt 0 14\n");
    } else if (strcmp(q.op, "ARG") == 0) {
        empilharArg(q.res);
    } else if (strcmp(q.op, "CALL") == 0) {
        traduzirChamadaBios(saida, q, ultimo_reg);
    } else if (strcmp(q.op, "MOVE") == 0) {
        if (q.arg1[0] == '$')
            emitirFormato2(saida, "move", q.res, q.arg1, "_");
        else
            carregarLiteral(saida, q.res, q.arg1);
    } else if (strcmp(q.op, "BEQ") == 0 || strcmp(q.op, "BNE") == 0 ||
               strcmp(q.op, "BLT") == 0 || strcmp(q.op, "BLE") == 0 ||
               strcmp(q.op, "BGT") == 0 || strcmp(q.op, "BGE") == 0) {
        paraMinusculo(q.op);
        const char *rs = operandoBios(saida, q.res, REG_AUX1);
        const char *rt = operandoBios(saida, q.arg1, REG_AUX2);
        emitirFormato3(saida, q.op, rs, rt, q.arg2);
    } else if (strcmp(q.op, "ADD") == 0 || strcmp(q.op, "SUB") == 0 ||
               strcmp(q.op, "MULT") == 0 || strcmp(q.op, "DIV") == 0 ||
               strcmp(q.op, "MOD") == 0) {
        paraMinusculo(q.op);
        const char *rs = operandoBios(saida, q.arg1, REG_AUX1);
        const char *rt = operandoBios(saida, q.arg2, REG_AUX2);
        emitirFormato1(saida, strcmp(q.op, "mod") == 0 ? "rem" : q.op, q.res, rs, rt);
    } else {
        fprintf(stderr, "ERRO ASSEMBLY bios-so: operacao IR indisponivel: %s.\n", q.op);
        ctxAssembly->has_errors = 1;
    }
}

void carregarOperando(FILE *saida, const char *valor, const char *registradorDestino) { //Carrega um operando em um registrador
    if (ehNumero(valor)) { //Se o valor for número
        carregarLiteral(saida, registradorDestino, valor);
    }
    else if (ehSimboloMemoria(valor)) { //Se o valor for variável de memória
        char endereco[MAX_CAMPO];

        enderecoSimboloComoString(valor, endereco);
        emitirFormato4(saida, "load", registradorDestino, endereco);
    }
    else { //Assume que é registrador/temporário
        emitirFormato2(saida, "move", registradorDestino, valor, "_");
    }
}

void salvarEmDestino(FILE *saida, const char *destino, const char *registradorValor) { //Salva o valor de um registrador no lugar correto
    if (ehSimboloMemoria(destino)) { //Se o valor for variável de memória
        char endereco[MAX_CAMPO];

        enderecoSimboloComoString(destino, endereco);
        emitirFormato4(saida, "store", registradorValor, endereco);
    }
    else { //Assume que é registrador/temporário
        emitirFormato2(saida, "move", destino, registradorValor, "_");
    }
}

void carregarValorDeRetorno( FILE *saida, const char *valor) { //Prepara o valor de retorno de uma função
    if (campoVazio(valor)) {
        return;
    }

    carregarOperando(saida, valor, REG_RET);
}

/* Tradução das quádruplas do code_generator */
void traduzirAritmetica(FILE *saida, Quadrupla q) { //Aritmética
    char op[16];
    const char *destinoOperacao;

    strcpy(op, q.op);
    paraMinusculo(op);

    carregarOperando(saida, q.arg1, REG_AUX1);
    carregarOperando(saida, q.arg2, REG_AUX2);

    if (ehSimboloMemoria(q.res)) {
        destinoOperacao = REG_AUX3;
    }
    else {
        destinoOperacao = q.res;
    }

    if (strcmp(q.op, "ADD") == 0) {
        emitirFormato1(saida, "add", destinoOperacao, REG_AUX1, REG_AUX2);
    }
    else if (strcmp(q.op, "SUB") == 0) {
        emitirFormato1(saida, "sub", destinoOperacao, REG_AUX1, REG_AUX2);
    }
    else if (strcmp(q.op, "MULT") == 0) {
        emitirFormato1(saida, "mult", destinoOperacao, REG_AUX1, REG_AUX2);
    }
    else if (strcmp(q.op, "DIV") == 0) {
        emitirFormato1(saida, "div", destinoOperacao, REG_AUX1, REG_AUX2);
    }
    else if (strcmp(q.op, "MOD") == 0) {
        emitirFormato1(saida, "rem", destinoOperacao, REG_AUX1, REG_AUX2);
    }

    if (ehSimboloMemoria(q.res)) {
        salvarEmDestino(saida, q.res, REG_AUX3);
    }
}

void traduzirMove(FILE *saida, Quadrupla q) { //Atribuição
    if (ehSimboloMemoria(q.res)) {
        carregarOperando(saida, q.arg1, REG_AUX1);
        salvarEmDestino(saida, q.res, REG_AUX1);
    }
    else {
        if (ehNumero(q.arg1)) {
            carregarLiteral(saida, q.res, q.arg1);
        }
        else if (ehSimboloMemoria(q.arg1)) {
            char endereco[MAX_CAMPO];

            enderecoSimboloComoString(q.arg1, endereco);
            emitirFormato4(saida, "load", q.res, endereco);
        }
        else {
            emitirFormato2(saida, "move", q.res, q.arg1, "_");
        }
    }
}

void traduzirBranch(FILE *saida, Quadrupla q) { //Branches
    char op[16];

    strcpy(op, q.op);
    paraMinusculo(op);

    carregarOperando(saida, q.res, REG_AUX1);
    carregarOperando(saida, q.arg1, REG_AUX2);

    emitirFormato3(saida, op, REG_AUX1, REG_AUX2, q.arg2);
}

static void traduzirIntrinsecoKernel(FILE *saida, const IntrinsecoKernel *intrinseco,
                                    const char *destino) {
    switch (intrinseco->operacao) {
    case K_PREPARAR:
        carregarOperando(saida, pegarArg(0), REG_AUX1);
        fprintf(saida, "config_preparar %s\n", REG_AUX1);
        break;
    case K_PUBLICAR:
        carregarOperando(saida, pegarArg(0), REG_AUX1);
        fprintf(saida, "config_publicar %s\n", REG_AUX1);
        break;
    case K_FASE:
        carregarOperando(saida, pegarArg(1), REG_AUX1);
        fprintf(saida, "config_fase %s %s\n", REG_AUX1, pegarArg(0));
        break;
    case K_INICIAR:
        fprintf(saida, "iniciar_usuario 0\n");
        break;
    case K_LER:
        carregarOperando(saida, pegarArg(0), REG_AUX1);
        emitirFormato4(saida, "loadI", campoVazio(destino) ? REG_AUX2 : destino, REG_AUX1);
        break;
    }
}

void traduzirCall(FILE *saida, Quadrupla q) { //Chamada de função | Casos especiais: in e out
    const char *destino = q.res;
    const char *nomeFuncao = q.arg1; //Pega nome da função
    const IntrinsecoKernel *intrinseco =
        ctxAssembly->ligacaoKernel ? buscarIntrinsecoKernel(nomeFuncao) : NULL;

    if (!ehNumero(q.arg2) || atoi(q.arg2) != topoArgs || topoArgs > ctxAssembly->maxArgs) {
        fprintf(stderr, "ERRO ASSEMBLY: argumentos invalidos para %s (limite %d).\n",
                nomeFuncao, ctxAssembly->maxArgs);
        ctxAssembly->has_errors = 1;
        return;
    }
    if (intrinseco) {
        if (topoArgs != intrinseco->argumentos)
            ctxAssembly->has_errors = 1;
        else
            traduzirIntrinsecoKernel(saida, intrinseco, destino);
    } else if (strcmp(nomeFuncao, "input") == 0) {
        emitirFormato4(saida, "in", campoVazio(destino) ? REG_AUX1 : destino, "_");
    } else if (strcmp(nomeFuncao, "output") == 0) {
        carregarOperando(saida, pegarArg(0), REG_AUX1);
        emitirFormato4(saida, "out", REG_AUX1, "_");
    } else {
        int salvas = palavrasSalvas();
        int prologo = palavrasEntrada(escopoAtual, palavrasVetoresLocais);
        int apto = palavrasEntrada(nomeFuncao, contarVetoresLocais(nomeFuncao, 0));
        if (!cabeReserva(prologo + salvas + apto))
            return;
        reservarPilha(saida, "chamada", salvas);
        /*
        *   1) Percorre os argumentos salvos na pilha de argumentos
        *   2) Calcula o endereço de cada argumento
        *   3) Se o argumento for vetor, passa o endereço base
        *   4) Se não for vetor, passa o valor normal
        *   5) Grava cada argumento na área de argumentos da memória
        *   6) Salva o frame atual
        *   7) Emite jal para a função chamada
        *   8) Restaura o frame atual
        *   9) Se a função retorna valor, salva o valor do registrador de retorno no destino
        *   10) Limpa a pilha de argumentos
        */
        int i;
        
        for (i = 0; i < topoArgs; i++) {
            char enderecoArg[MAX_CAMPO];

            fprintf(saida, "# arg%d = %s\n", i, pilhaArgs[i]);

            sprintf(enderecoArg, "%d", ctxAssembly->baseArgs + i);

            if (ehArraySimbolo(pilhaArgs[i]))
                carregarBaseArray(saida, pilhaArgs[i], REG_AUX1);
            else
                carregarOperando(saida, pilhaArgs[i], REG_AUX1);

            emitirFormato4(saida, "store", REG_AUX1, enderecoArg);
        }

        salvarFrameAtual(saida);

        for (int r = TEMP_OFFSET; r <= TEMP_LIMITE_NORMAL; ++r)
            if (vivosNaChamada & (UINT64_C(1) << r))
                pushRegistrador(saida, nomesRegs[r]);

        emitirFormato5(saida, "jal", nomeFuncao);

        for (int r = TEMP_LIMITE_NORMAL; r >= TEMP_OFFSET; --r)
            if (vivosNaChamada & (UINT64_C(1) << r))
                popRegistrador(saida, nomesRegs[r]);
        restaurarFrameAtual(saida);

        if (!campoVazio(destino)) {
            salvarEmDestino(saida, destino, REG_RET);
        }
    }

    limparArgs();
}

void traduzirArray(FILE *saida, Quadrupla q) {
    /*
    * loadD é usado quando o índice é constante
    * Quando o índice está em variável/registrador, usamos endereço = base + índice e então usamos loadI
    */

    /*
    *   1) Carrega a base do vetor
    *   2) Decide onde o resultado será colocado
    *   3) Se houver deslocamento com imediato, usa loadD
    *   4) Se o índice for variável: carrega o índice, soma base + índice, usa loadI
    *   5) Se o destino for variável de memória, salva com store
    */

    if (strcmp(q.op, "LOAD_ARRAY") == 0) {
        const char *destinoLoad;

        fprintf(saida, "# %s = %s[%s]\n", q.res, q.arg1, q.arg2);

        carregarBaseArray(saida, q.arg1, REG_AUX1);

        if (ehSimboloMemoria(q.res)) {
            destinoLoad = REG_AUX3;
        }
        else {
            destinoLoad = q.res;
        }

        if (ehNumero(q.arg2)) {
            emitirFormato2(saida, "loadD", destinoLoad, REG_AUX1, q.arg2);
        }
        else {
            carregarIndiceArray(saida, q.arg2, REG_AUX2);
            emitirFormato1(saida, "add", REG_AUX2, REG_AUX1, REG_AUX2);
            emitirFormato4(saida, "loadI", destinoLoad, REG_AUX2);
        }

        if (ehSimboloMemoria(q.res)) {
            salvarEmDestino(saida, q.res, REG_AUX3);
        }
    }
    else if (strcmp(q.op, "STORE_ARRAY") == 0) {
        /* A lógica citada anteriormente em load_array é aplicada em store_array também */

        fprintf(saida, "# %s[%s] = %s\n", q.res, q.arg1, q.arg2);
        
        carregarBaseArray(saida, q.res, REG_AUX1);
        carregarOperando(saida, q.arg2, REG_AUX3);

        if (ehNumero(q.arg1)) {
            emitirFormato2(saida, "storeD", REG_AUX3, REG_AUX1, q.arg1);
        }
        else {
            carregarIndiceArray(saida, q.arg1, REG_AUX2);
            emitirFormato1(saida, "add", REG_AUX2, REG_AUX1, REG_AUX2);
            emitirFormato4(saida, "storeI", REG_AUX3, REG_AUX2);
        }
    }
}

void traduzirDeclaracao(FILE *saida, Quadrupla q) { //Gera comentários de reserva de memória e copia argumentos para parâmetros
    Simbolo *s;
    int endereco;
    int tamanho;
    int ehArray;
    char escopoDeclaracao[MAX_CAMPO];

    if (strcmp(q.op, "GLOBAL") == 0 ||
        strcmp(q.op, "GLOBAL_ARRAY") == 0 ||
        strcmp(q.op, "VAR_GLOBAL") == 0 ||
        strcmp(q.op, "ARRAY_GLOBAL") == 0) {
        strcpy(escopoDeclaracao, "global");
    }
    else {
        strcpy(escopoDeclaracao, escopoAtual);
    }

    /*
     * q.arg1 é o nome da variável/array/parâmetro, seguindo sua lógica atual.
     */
    s = buscar_simbolo_assembly_exato_ctx(ctxAssembly, q.arg1, escopoDeclaracao);

    if (s == NULL) {
        /*
         * Fallback: tenta busca visível.
         */
        s = buscarSimboloVisivelAssembly(q.arg1);
    }

    if (s == NULL) {
        fprintf(stderr,
                "ERRO ASSEMBLY: simbolo '%s' nao encontrado no escopo '%s'.\n",
                q.arg1,
                escopoDeclaracao);
        ctxAssembly->has_errors = 1;
        return;
    }

    endereco = s->endereco;
    tamanho = s->tamanho_mem;
    ehArray = s->eh_array;

    if (s->deslocPilha >= 0) {
        fprintf(saida, "# %s %s em FP+%d, %d palavras\n", q.op, s->nome, s->deslocPilha, tamanho);
        return;
    }

    if (endereco == -1) {
        fprintf(stderr, "ERRO ASSEMBLY: simbolo '%s' sem endereco de memoria.\n", s->nome);
        ctxAssembly->has_errors = 1;
        return;
    }

    if (ehArray) {
        fprintf(saida,
                "# %s %s reservado em mem[%d..%d]\n",
                q.op,
                s->nome,
                endereco,
                endereco + tamanho - 1);
    }
    else {
        fprintf(saida,
                "# %s %s reservado em mem[%d]\n",
                q.op,
                s->nome,
                endereco);
    }

    if (strcmp(q.op, "PARAM") == 0 || strcmp(q.op, "PARAM_ARRAY") == 0) {
        char enderecoArg[MAX_CAMPO];
        char enderecoParam[MAX_CAMPO];

        if (contadorParametrosFuncao >= ctxAssembly->maxArgs) {
            fprintf(stderr, "ERRO ASSEMBLY: funcao excede %d parametros.\n", ctxAssembly->maxArgs);
            ctxAssembly->has_errors = 1;
            return;
        }
        sprintf(enderecoArg, "%d", ctxAssembly->baseArgs + contadorParametrosFuncao);
        sprintf(enderecoParam, "%d", endereco);

        emitirFormato4(saida, "load", REG_AUX1, enderecoArg);
        emitirFormato4(saida, "store", REG_AUX1, enderecoParam);

        contadorParametrosFuncao++;
    }
}

static int contarVetoresLocais(const char *funcao, int alocar) {
    int total = 0;
    for (Escopo *e = ctxAssembly->lista_escopos; e; e = e->next_all)
        for (Simbolo *s = e->simbolos; s; s = s->prox)
            if (strcmp(s->escopo_nome, funcao) == 0 &&
                strcmp(s->categoria_nome, "ARRAY_LOCAL") == 0) {
                if (alocar) s->deslocPilha = total;
                total += s->tamanho_mem;
            }
    return total;
}

static void retirarVetoresLocais(FILE *saida) {
    if (palavrasVetoresLocais) {
        fprintf(saida, "addi %s %s %d\n", REG_SP, REG_SP, palavrasVetoresLocais);
        popRegistrador(saida, REG_FP);
    }
}

void traduzirQuadrupla(FILE *saida, Quadrupla q) { //Identifica o tipo da quádrupla e chama a função de tradução correta
    if (strcmp(q.op, "ADD") == 0 || strcmp(q.op, "SUB") == 0 || strcmp(q.op, "MULT") == 0 || strcmp(q.op, "DIV") == 0 || strcmp(q.op, "MOD") == 0) {
        traduzirAritmetica(saida, q);
    }
    else if (strcmp(q.op, "MOVE") == 0) {
        traduzirMove(saida, q);
    }
    else if (strcmp(q.op, "LABEL") == 0) {
        fprintf(saida, "%s:\n", q.res);
    }
    else if (strcmp(q.op, "GOTO") == 0) {
        emitirFormato5(saida, "jump", q.res);
    }
    else if (strcmp(q.op, "BEQ") == 0 || strcmp(q.op, "BNE") == 0 || strcmp(q.op, "BGT") == 0 || strcmp(q.op, "BGE") == 0 || strcmp(q.op, "BLT") == 0 || strcmp(q.op, "BLE") == 0) {
        traduzirBranch(saida, q);
    }
    else if (strcmp(q.op, "ARG") == 0) {
        empilharArg(q.res);
    }
    else if (strcmp(q.op, "CALL") == 0) {
        traduzirCall(saida, q);
    }
    else if (strcmp(q.op, "RETURN") == 0) {
        carregarValorDeRetorno(saida, q.res);
        if (strcmp(escopoAtual, "main") == 0) {
            emitirFormato5(saida, "jump", labelSaidaMain);
        } else {
            retirarVetoresLocais(saida);
            popRA(saida);
            emitirFormato4(saida, "jumpR", REG_RA, "_");
        }
    }
    else if (strcmp(q.op, "FUNC") == 0) {
        //(FUNC, tipo, nome, _) q.arg1 = nome da função
        strcpy(escopoAtual, q.arg1);
        contadorParametrosFuncao = 0;
        palavrasVetoresLocais = contarVetoresLocais(escopoAtual, 1);

        fprintf(saida, "%s:\n", q.arg1);
        int reserva = palavrasEntrada(escopoAtual, palavrasVetoresLocais);
        if (!cabeReserva(reserva))
            return;
        reservarPilha(saida, "entrada", reserva);

        if (strcmp(q.arg1, "main") != 0) {
            pushRA(saida);
        }
        if (palavrasVetoresLocais) {
            pushRegistrador(saida, REG_FP);
            fprintf(saida, "subi %s %s %d\n", REG_SP, REG_SP, palavrasVetoresLocais);
            fprintf(saida, "addi %s %s 1\n", REG_FP, REG_SP);
        }
    }
    else if (strcmp(q.op, "END_FUNC") == 0) {
        if (strcmp(escopoAtual, "main") == 0) {
            if (ctxAssembly->perfilSO)
                fprintf(saida, "loadIM %s 0\n", REG_RET);
            fprintf(saida, "%s:\n", labelSaidaMain);
            retirarVetoresLocais(saida);
            fprintf(saida, "%s\n", habilitarSaidaSO ? "syscall 4" : "halt");
        } else {
            retirarVetoresLocais(saida);
            popRA(saida);
            emitirFormato4(saida, "jumpR", REG_RA, "_");
        }

        fprintf(saida, "# fim de funcao\n");
        strcpy(escopoAtual, "global");
    }
    else if (strcmp(q.op, "GLOBAL") == 0 || strcmp(q.op, "LOCAL") == 0 || strcmp(q.op, "PARAM") == 0 || strcmp(q.op, "GLOBAL_ARRAY") == 0 || strcmp(q.op, "LOCAL_ARRAY") == 0 ||strcmp(q.op, "PARAM_ARRAY") == 0) {
        traduzirDeclaracao(saida, q);
    }
    else if (strcmp(q.op, "LOAD_ARRAY") == 0 || strcmp(q.op, "STORE_ARRAY") == 0) {
        traduzirArray(saida, q);
    }
    else {
        fprintf(stderr, "ERRO ASSEMBLY: operacao intermediaria nao suportada: %s.\n", q.op);
        ctxAssembly->has_errors = 1;
    }
}

static Simbolo *buscarSimboloVisivelAssembly(const char *nome) { //Busca um símbolo visível no escopo atual
    if (ctxAssembly == NULL || campoVazio(nome) || ehNumero(nome)) {
        return NULL;
    }

    if (nome[0] == '%') {
        for (Escopo *e = ctxAssembly->lista_escopos; e; e = e->next_all)
            for (Simbolo *s = e->simbolos; s; s = s->prox)
                if (strcmp(s->nomeIR, nome) == 0)
                    return s;
        return NULL;
    }
    return buscar_simbolo_assembly_visivel_ctx(ctxAssembly, nome, escopoAtual);
}
