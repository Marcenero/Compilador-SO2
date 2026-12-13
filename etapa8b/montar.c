#include "geradorBinario.h"
#include <ctype.h>
#include <errno.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    if (argc != 4 || !argv[1][0]) {
        fprintf(stderr, "Uso: montar ORIGEM ASSEMBLY SAIDA\n");
        return 1;
    }
    for (const char *p = argv[1]; *p; p++) {
        if (!isdigit((unsigned char)*p)) {
            fprintf(stderr, "Erro: origem deve ser decimal nao negativa.\n");
            return 1;
        }
    }
    errno = 0;
    unsigned long origem = strtoul(argv[1], NULL, 10);
    if (errno == ERANGE || origem > 2047) {
        fprintf(stderr, "Erro: origem fora da RAM de instrucoes.\n");
        return 1;
    }
    gerarBinarioComOrigem(argv[2], argv[3], (unsigned)origem);
    return 0;
}
