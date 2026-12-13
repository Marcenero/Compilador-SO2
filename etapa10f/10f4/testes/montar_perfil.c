#include "geradorBinario.h"
#include <string.h>

int main(int argc, char **argv) {
    if (argc != 4)
        return 2;
    if (strcmp(argv[1], "kernel-so") == 0)
        return gerarBinarioKernel(argv[2], argv[3]);
    if (strcmp(argv[1], "user-so") == 0)
        return gerarBinarioSO(argv[2], argv[3]);
    return 2;
}
