/* parser_context.h - Contexto do Parser */
#ifndef PARSER_CONTEXT_H
#define PARSER_CONTEXT_H

#include <stdio.h>

#ifndef MAX_CAMPO
#define MAX_CAMPO 64
#endif

#ifndef VAR_BASE
#define VAR_BASE 16
#endif

#ifndef VAR_LIMITE
#define VAR_LIMITE 154
#endif

/* Declarações */
struct treeNode;

typedef enum {
    TYPE_INT,
    TYPE_VOID,
    TYPE_INT_ARRAY,
    TYPE_ERROR
} TipoVar;

typedef enum {
    KIND_VAR,
    KIND_ARRAY,
    KIND_FUNC
} TipoSimbolo;

typedef struct Simbolo Simbolo;
typedef struct Escopo Escopo;

struct Simbolo {
    char *nome;

    TipoVar tipo;
    TipoSimbolo kind;

    int tamanho;

    int num_params;
    TipoVar *param_types;

    int linha;
    int is_param;

    Escopo *def_scope;
    Simbolo *prox;

    char escopo_nome[MAX_CAMPO];      /* global, main, fat, gcd... */
    char categoria_nome[MAX_CAMPO];   /* VAR_GLOBAL, VAR_LOCAL, ARRAY, PARAM, FUNC... */
    char nomeIR[16];

    int endereco;
    int tamanho_mem;
    int eh_array;
    int deslocPilha;
};

struct Escopo {
    Simbolo *simbolos;
    Escopo *pai;
    Escopo *next_all;
};

typedef struct ParserContext {
    struct treeNode *ast_root;

    struct Escopo *escopo_atual;
    struct Escopo *lista_escopos;

    int has_errors;

    int proxVar;
    int proxSimbolo;
    int limiteVar;
    int baseArgs;
    int maxArgs;
    int topoPilha;
    int perfilSO;
    int perfilBios;
    const char *ligacaoKernel;
    int dadosSeparados;
    char funcao_atual[MAX_CAMPO];
} ParserContext;

ParserContext* parser_context_create(void);
void parser_context_destroy(ParserContext *ctx);

/* Escopos */
void enter_scope_ctx(ParserContext *ctx);
void leave_scope_ctx(ParserContext *ctx);
void free_all_scopes_ctx(ParserContext *ctx);

/* Tabela de símbolos */
Simbolo* lookup_symbol_ctx(ParserContext *ctx, const char *nome);
Simbolo* lookup_symbol_current_ctx(ParserContext *ctx, const char *nome);

void insert_symbol_ctx(ParserContext *ctx, const char *nome, TipoVar tipo, TipoSimbolo kind, int linha);
void insert_array_ctx(ParserContext *ctx, const char *nome, int tamanho, int linha);
void insert_function_ctx(ParserContext *ctx, const char *nome, TipoVar tipo_retorno, int linha);

/* Controle de função atual */
void set_funcao_atual_ctx(ParserContext *ctx, const char *nome);
void reset_funcao_atual_ctx(ParserContext *ctx);

/* Campos extras da tabela */
int completar_simbolo_tabela_ctx(
    ParserContext *ctx,
    Simbolo *s,
    const char *categoria,
    int tamanho_mem,
    int eh_array
);

TipoVar check_expression_type_ctx(ParserContext *ctx, const char *op, TipoVar t1, TipoVar t2, int linha);

void ExibirTabelaSimbolos_ctx(ParserContext *ctx);

/* Funções auxiliares para a geração de assembly */
Simbolo* buscar_simbolo_assembly_exato_ctx(ParserContext *ctx, const char *nome, const char *escopo_nome);

Simbolo* buscar_simbolo_assembly_visivel_ctx(ParserContext *ctx, const char *nome, const char *escopo_atual);

#endif /* PARSER_CONTEXT_H */
