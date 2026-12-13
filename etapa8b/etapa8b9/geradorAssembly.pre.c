#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include "parser_context.h"
#include "geradorAssembly.h"

/* Pilha simples para guardar ARG antes de CALL */
static char pilhaArgs[MAX_ARGS][MAX_CAMPO];
static int topoArgs = 0;

/* Gerenciamento de registradores temporários */
static int ehRegistradorTemporarioCodigo(const char *campo);
static void deslocarRegistradorTemporario(char *campo);
static void ajustarRegistradoresTemporarios(Quadrupla *q);

/* Contexto do parser usado para consultar a tabela de símbolos */
static ParserContext *ctxAssembly = NULL;

/* Função auxiliar para buscar símbolos */
static Simbolo *buscarSimboloVisivelAssembly(const char *nome);

/* Escopo atual usado para diferenciar variáveis de funções diferentes */
static char escopoAtual[MAX_CAMPO] = "global";

/* Conta os parâmetros da função atual */
static int contadorParametrosFuncao = 0;

/* Indica se a função tem RETURN */
static int funcaoAtualTemReturn = 0;
/* O lexer C- não aceita '_' em identificadores; labels gerados usam L<número>. */
static int habilitarSaidaSO = 0;
static const char *const labelSaidaSO = "_so_exit_main";

/* Função principal */
int gerarAssemblyCustomizado(const char *arqEntrada, const char *arqSaida, ParserContext *ctx) {
    return gerarAssemblyCustomizadoModo(arqEntrada, arqSaida, ctx, 0);
}

int gerarAssemblyCustomizadoModo(const char *arqEntrada, const char *arqSaida, ParserContext *ctx, int so_exit) {
    //arqEntrada = "codigo_intermediario.txt"
    FILE *entrada = fopen(arqEntrada, "r");
    //arqSaida = "assembly_customizado.txt"
    FILE *saida = fopen(arqSaida, "w");

    char linha[MAX_LINHA];
    Quadrupla q;

    if (ctx == NULL) {
        fprintf(stderr, "Erro: contexto do parser nulo no gerador assembly.\n");
        return 1;
    }

    ctxAssembly = ctx;
    habilitarSaidaSO = so_exit != 0;

    /*
    topoArgs = 0;
    strcpy(escopoAtual, "global");
    contadorParametrosFuncao = 0;
    funcaoAtualTemReturn = 0;
    */

    if (entrada == NULL) {
        fprintf(stderr, "Erro: nao foi possivel abrir %s\n", arqEntrada);
        return 1;
    }

    if (saida == NULL) {
        fprintf(stderr, "Erro: nao foi possivel criar %s\n", arqSaida);
        fclose(entrada);
        return 1;
    }

    fprintf(saida, "loadIM %s %d\n", REG_SP, STACK_BASE); //Início do stack pointer
    fprintf(saida, "jump main\n"); //Garante que a execução comece pela função main

    while (fgets(linha, sizeof(linha), entrada) != NULL) {
        if (lerQuadrupla(linha, &q)) {
            ajustarRegistradoresTemporarios(&q);
            traduzirQuadrupla(saida, q);
        }
    }

    fprintf(saida, "halt\n"); //Fim de arquivo

    fclose(entrada);
    fclose(saida);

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
        fprintf(stderr, "Erro: pilha de argumentos cheia.\n");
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
    if (fecha != NULL) {
        *fecha = '\0';
    }

    //Preenche os campos da instrução
    token = strtok(linha, ",");
    if (token == NULL) return 0;
    strcpy(q->op, token);
    trim(q->op);

    token = strtok(NULL, ",");
    if (token == NULL) return 0;
    strcpy(q->res, token);
    trim(q->res);

    token = strtok(NULL, ",");
    if (token == NULL) return 0;
    strcpy(q->arg1, token);
    trim(q->arg1);

    token = strtok(NULL, ",");
    if (token == NULL) return 0;
    strcpy(q->arg2, token);
    trim(q->arg2);

    return 1;
}

/* Gerenciamento de registradores temporários */
static int ehRegistradorTemporarioCodigo(const char *campo) { //Verifica se um campo é temporário
    int i;

    if (campo == NULL || campo[0] != 't' || campo[1] == '\0') {
        return 0;
    }

    for (i = 1; campo[i] != '\0'; i++) {
        if (!isdigit((unsigned char)campo[i])) {
            return 0;
        }
    }

    return 1;
}

static void deslocarRegistradorTemporario(char *campo) { //Soma um deslocamento aos temporários para evitar conflito com especiais
    int numero;
    int novoNumero;

    if (!ehRegistradorTemporarioCodigo(campo)) {
        return;
    }

    numero = atoi(campo + 1);

    //t61, t62 e t63 são registradores especiais, então não deslocamos
    if (numero >= 61) return;

    novoNumero = numero + TEMP_OFFSET;

    if (novoNumero > TEMP_LIMITE_NORMAL) {
        fprintf(stderr, "Temporario %s foi deslocado para t%d, mas pode conflitar com registradores especiais.\n", campo, novoNumero);
    }

    sprintf(campo, "t%d", novoNumero);
}

static void ajustarRegistradoresTemporarios(Quadrupla *q) {
    deslocarRegistradorTemporario(q->res);
    deslocarRegistradorTemporario(q->arg1);
    deslocarRegistradorTemporario(q->arg2);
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
            strcmp(s->categoria_nome, "ARRAY_LOCAL") == 0 ||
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

void carregarEnderecoSimbolo(FILE *saida, const char *nome, const char *registradorDestino) { //Carrega no RD o endereço base de um símbolo na memória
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
    fprintf(saida, "%s %s %s %s\n", op, rd, rs, rt);
}

void emitirFormato2(FILE *saida, const char *op, const char *rd, const char *rs, const char *im) { //Operações com imediato e load e store I e D
    if (campoVazio(rs)) {
        fprintf(saida, "%s %s %s\n", op, rd, im);
    } 
    else if (campoVazio(im)) {
        fprintf(saida, "%s %s %s\n", op, rd, rs);
    } 
    else {
        fprintf(saida, "%s %s %s %s\n", op, rd, rs, im);
    }
}

void emitirFormato3(FILE *saida, const char *op, const char *rs, const char *rt, const char *labelOuIm) { //Branches
    fprintf(saida, "%s %s %s %s\n", op, rs, rt, labelOuIm);
}

void emitirFormato4(FILE *saida, const char *op, const char *reg, const char *enderecoOuPorta) { //Memória ou E/S
    if (campoVazio(enderecoOuPorta)) {
        fprintf(saida, "%s %s\n", op, reg);
    } 
    else {
        fprintf(saida, "%s %s %s\n", op, reg, enderecoOuPorta);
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

void carregarOperando(FILE *saida, const char *valor, const char *registradorDestino) { //Carrega um operando em um registrador
    if (ehNumero(valor)) { //Se o valor for número
        emitirFormato2(saida, "loadIM", registradorDestino, "_", valor);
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
            emitirFormato2(saida, "loadIM", q.res, "_", q.arg1);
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

void traduzirCall(FILE *saida, Quadrupla q) { //Chamada de função | Casos especiais: in e out
    const char *destino = q.res;
    const char *nomeFuncao = q.arg1; //Pega nome da função

    if (strcmp(nomeFuncao, "input") == 0) { //input -> in
        if (!campoVazio(destino)) {
            emitirFormato4(saida, "in", destino, "_");
        }
    }
    else if (strcmp(nomeFuncao, "output") == 0) { //output -> out
        const char *valor = "_";

        if (topoArgs > 0) { //Pega último argumento
            valor = pegarArg(topoArgs - 1);
        }

        carregarOperando(saida, valor, REG_AUX1); //Carrega valor do argumento
        emitirFormato4(saida, "out", REG_AUX1, "_");
    }
    else {
        /* Chamada comum. */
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

            sprintf(enderecoArg, "%d", ARG_BASE + i);

            if (ehArraySimbolo(pilhaArgs[i])) {
                if (ehParametroArray(pilhaArgs[i])) {
                    carregarOperando(saida, pilhaArgs[i], REG_AUX1);
                }
                else {
                    carregarEnderecoSimbolo(saida, pilhaArgs[i], REG_AUX1);
                }
            }
            else {
                carregarOperando(saida, pilhaArgs[i], REG_AUX1);
            }

            emitirFormato4(saida, "store", REG_AUX1, enderecoArg);
        }

        salvarFrameAtual(saida);

        emitirFormato5(saida, "jal", nomeFuncao);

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
        fprintf(saida,
                "# ERRO: simbolo '%s' nao encontrado na tabela do parser no escopo '%s'\n",
                q.arg1,
                escopoDeclaracao);
        return;
    }

    endereco = s->endereco;
    tamanho = s->tamanho_mem;
    ehArray = s->eh_array;

    if (endereco == -1) {
        fprintf(saida,
                "# ERRO: simbolo '%s' encontrado, mas sem endereco de memoria\n",
                q.arg1);
        return;
    }

    if (ehArray) {
        fprintf(saida,
                "# %s %s reservado em mem[%d..%d]\n",
                q.op,
                q.arg1,
                endereco,
                endereco + tamanho - 1);
    }
    else {
        fprintf(saida,
                "# %s %s reservado em mem[%d]\n",
                q.op,
                q.arg1,
                endereco);
    }

    if (strcmp(q.op, "PARAM") == 0 || strcmp(q.op, "PARAM_ARRAY") == 0) {
        char enderecoArg[MAX_CAMPO];
        char enderecoParam[MAX_CAMPO];

        sprintf(enderecoArg, "%d", ARG_BASE + contadorParametrosFuncao);
        sprintf(enderecoParam, "%d", endereco);

        emitirFormato4(saida, "load", REG_AUX1, enderecoArg);
        emitirFormato4(saida, "store", REG_AUX1, enderecoParam);

        contadorParametrosFuncao++;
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
        funcaoAtualTemReturn = 1;

        carregarValorDeRetorno(saida, q.res);

        if (strcmp(escopoAtual, "main") != 0) {
            popRA(saida);
        }

        if (habilitarSaidaSO && strcmp(escopoAtual, "main") == 0)
            emitirFormato5(saida, "jump", labelSaidaSO);
        else
            emitirFormato4(saida, "jumpR", REG_RA, "_");
    }
    else if (strcmp(q.op, "FUNC") == 0) {
        //(FUNC, tipo, nome, _) q.arg1 = nome da função
        strcpy(escopoAtual, q.arg1);
        contadorParametrosFuncao = 0;
        funcaoAtualTemReturn = 0;

        fprintf(saida, "%s:\n", q.arg1);

        if (strcmp(q.arg1, "main") != 0) {
            pushRA(saida);
        }
    }
    else if (strcmp(q.op, "END_FUNC") == 0) {
        if (habilitarSaidaSO && strcmp(escopoAtual, "main") == 0)
            fprintf(saida, "%s:\nsyscall 4\n", labelSaidaSO);
        if (!funcaoAtualTemReturn && strcmp(escopoAtual, "main") != 0) {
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
        fprintf(saida, "# instrucao nao tratada: (%s, %s, %s, %s)\n", q.op, q.res, q.arg1, q.arg2);
    }
}

static Simbolo *buscarSimboloVisivelAssembly(const char *nome) { //Busca um símbolo visível no escopo atual
    if (ctxAssembly == NULL || campoVazio(nome) || ehNumero(nome)) {
        return NULL;
    }

    return buscar_simbolo_assembly_visivel_ctx(ctxAssembly, nome, escopoAtual);
}
