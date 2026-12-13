#include "geradorBinario.h"

int main(int argc, char **argv) {
    if (argc != 2)
        return 2;
    return gerarBinarioBios(argv[1], "codigo_binario.txt", "bios.simbolos.json", "bios.metadados.json");
}
