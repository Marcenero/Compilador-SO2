#include "geradorBinario.h"

int main(int argc, char **argv)
{
    if (argc != 3)
        return 1;
    return gerarBinarioSO(argv[1], argv[2]);
}
