#ifndef KERNEL_INTRINSECOS_H
#define KERNEL_INTRINSECOS_H

#include "parser_context.h"
#include <string.h>

typedef enum {
    K_PREPARAR,
    K_PUBLICAR,
    K_FASE,
    K_INICIAR,
    K_LER
} OperacaoKernel;

typedef struct {
    const char *nome;
    OperacaoKernel operacao;
    TipoVar retorno;
    int argumentos;
} IntrinsecoKernel;

static const IntrinsecoKernel intrinsecosKernel[] = {
    {"kpreparar", K_PREPARAR, TYPE_VOID, 1},
    {"kpublicar", K_PUBLICAR, TYPE_VOID, 1},
    {"kfase", K_FASE, TYPE_VOID, 2},
    {"kiniciar", K_INICIAR, TYPE_VOID, 0},
    {"kler", K_LER, TYPE_INT, 1},
    {NULL, K_INICIAR, TYPE_VOID, 0}
};

static inline const IntrinsecoKernel *buscarIntrinsecoKernel(const char *nome) {
    for (const IntrinsecoKernel *i = intrinsecosKernel; i->nome; ++i)
        if (strcmp(i->nome, nome) == 0)
            return i;
    return NULL;
}

#endif
