#ifndef GERADOR_BINARIO_H
#define GERADOR_BINARIO_H

#include <stdio.h>
#include <stdint.h>

//Tamanho máximo de uma linha lida do arquivo assembly
#define MAX_LINHA 256
//Quantidade máxima de labels que o montador aceita
#define MAX_LABELS 512
//Quantidade máxima de partes/tokens de uma instrução
//Ex.: add t2 t0 t1 -> 4 tokens
#define MAX_TOKENS 8

typedef struct {
    const char *nome;
    int opcode;
} EntradaOpcode;

typedef struct {
    char nome[64];
    int endereco;
} Label;

int limparSaidaBinaria(const char *saida);
int gerarBinario(const char *arqEntrada, const char *arqSaida);
int gerarBinarioSO(const char *arqEntrada, const char *arqSaida);
int gerarBinarioKernel(const char *arqEntrada, const char *arqSaida);
int gerarBinarioBios(const char *arqEntrada, const char *arqSaida,
                    const char *simbolos, const char *metadados);
void gerarBinarioComOrigem(const char *arqEntrada, const char *arqSaida, unsigned origem);

#endif
