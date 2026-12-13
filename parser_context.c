#include "parser_context.h"
#include <string.h>
#include <stdlib.h>

ParserContext* parser_context_create(void) {
    ParserContext *ctx = (ParserContext*)malloc(sizeof(ParserContext));

    if (!ctx) return NULL;

    ctx->ast_root = NULL;
    ctx->escopo_atual = NULL;
    ctx->lista_escopos = NULL;
    ctx->has_errors = 0;

    ctx->proxVar = VAR_BASE;
    ctx->proxSimbolo = 0;
    ctx->limiteVar = VAR_LIMITE;
    ctx->baseArgs = 0;
    ctx->maxArgs = 16;
    ctx->topoPilha = 155;
    ctx->perfilSO = 0;
    ctx->perfilBios = 0;
    ctx->ligacaoKernel = NULL;
    ctx->dadosSeparados = 0;
    strcpy(ctx->funcao_atual, "global");

    return ctx;
}

void parser_context_destroy(ParserContext *ctx) {
    if (!ctx) return;
    free(ctx);
}

Simbolo* buscar_simbolo_assembly_exato_ctx(ParserContext *ctx, const char *nome, const char *escopo_nome) {
    Escopo *e;

    if (ctx == NULL || nome == NULL || escopo_nome == NULL) {
        return NULL;
    }

    e = ctx->lista_escopos;

    while (e != NULL) {
        Simbolo *s = e->simbolos;

        while (s != NULL) {
            if (strcmp(s->nome, nome) == 0 &&
                strcmp(s->escopo_nome, escopo_nome) == 0) {
                return s;
            }

            s = s->prox;
        }

        e = e->next_all;
    }

    return NULL;
}

Simbolo* buscar_simbolo_assembly_visivel_ctx(ParserContext *ctx, const char *nome, const char *escopo_atual) {
    Simbolo *s;

    if (ctx == NULL || nome == NULL) {
        return NULL;
    }

    if (escopo_atual != NULL && escopo_atual[0] != '\0') {
        s = buscar_simbolo_assembly_exato_ctx(ctx, nome, escopo_atual);

        if (s != NULL) {
            return s;
        }
    }

    return buscar_simbolo_assembly_exato_ctx(ctx, nome, "global");
}
