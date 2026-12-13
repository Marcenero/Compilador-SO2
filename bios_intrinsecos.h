#ifndef BIOS_INTRINSECOS_H
#define BIOS_INTRINSECOS_H

#include <string.h>
#include "parser_context.h"

enum { BIOS_PRIMEIRO_LOCAL = 3, BIOS_ULTIMO_REG = 59, BIOS_MAX_PALAVRAS = 1024 };

typedef struct {
    const char *nome;
    const char *instrucao;
    TipoVar retorno;
    int argumentos;
} IntrinsecoBios;

static const IntrinsecoBios intrinsecosBios[] = {
    {"bcarregar", "bootload", TYPE_VOID, 1},
    {"bfinalizar", "bootend", TYPE_VOID, 0},
    {"bfalha", "halt", TYPE_VOID, 1},
    {"band", "and", TYPE_INT, 2},
    {"bor", "or", TYPE_INT, 2},
    {"bxor", "xor", TYPE_INT, 2},
    {"bmove", "move", TYPE_INT, 1},
    {"bslt", "slt", TYPE_INT, 2},
    {NULL, NULL, TYPE_VOID, 0}
};

static inline const IntrinsecoBios *buscarIntrinsecoBios(const char *nome) {
    for (const IntrinsecoBios *i = intrinsecosBios; i->nome; ++i)
        if (strcmp(i->nome, nome) == 0)
            return i;
    return NULL;
}

#endif
