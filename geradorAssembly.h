#ifndef GERADOR_ASSEMBLY_H
#define GERADOR_ASSEMBLY_H

#include <stdio.h>
#include "parser_context.h"

#define MAX_ARGS 32
#define MAX_CAMPO 64
#define MAX_LINHA 256
#define MAX_SIMBOLOS 256

//Definições para registradores temporários
#define TEMP_OFFSET 3
#define TEMP_LIMITE_NORMAL 59

#define ARG_BASE 0
#define ARG_LIMITE 15

#define VAR_BASE 16
#define VAR_LIMITE 154

//Pilha pode guardar até 100 valores
#define STACK_BASE 155
#define STACK_LIMITE 255

#define REG_SP "t61" //Stack pointer
#define REG_RET "t62" //Retorno
#define REG_RA "t63" //Return address
#define REG_FP "t60" //Base dos vetores locais da ativação

//Registradores auxiliares
#define REG_AUX1 "t0"
#define REG_AUX2 "t1"
#define REG_AUX3 "t2"

typedef struct {
    char op[MAX_CAMPO];
    char res[MAX_CAMPO];
    char arg1[MAX_CAMPO];
    char arg2[MAX_CAMPO];
} Quadrupla;

/* Função principal */
int gerarAssemblyCustomizado(const char *arquivoEntrada, const char *arquivoSaida, ParserContext *ctx);
int gerarAssemblyCustomizadoModo(const char *arquivoEntrada, const char *arquivoSaida, ParserContext *ctx, int so_exit);

/* Funções auxiliares */
void trim(char *s);
int campoVazio(const char *s);
int ehNumero(const char *s);
void paraMinusculo(char *s);
int lerQuadrupla(const char *linhaOriginal, Quadrupla *q);

/* Emissão de assembly customizado */
void emitirFormato1(FILE *saida, const char *op, const char *rd, const char *rs, const char *rt);
void emitirFormato2(FILE *saida, const char *op, const char *rd, const char *rs, const char *im);
void emitirFormato3(FILE *saida, const char *op, const char *rs, const char *rt, const char *labelOuIm);
void emitirFormato4(FILE *saida, const char *op, const char *reg, const char *enderecoOuPorta);
void emitirFormato5(FILE *saida, const char *op, const char *im);

/* Operandos e memória */
int ehSimboloMemoria(const char *nome);
void enderecoSimboloComoString(const char *nome, char *endereco);
void carregarOperando(FILE *saida, const char *valor, const char *registradorDestino);
void salvarEmDestino(FILE *saida, const char *destino, const char *registradorValor);
void carregarValorDeRetorno(FILE *saida, const char *valor);

/* Pilha de argumentos */
void empilharArg(const char *valor);
const char* pegarArg(int indice);
void limparArgs(void);

/* Gerenciamento de pilha */
void pushRA(FILE *saida);
void popRA(FILE *saida);
void pushRegistrador(FILE *saida, const char *reg);
void popRegistrador(FILE *saida, const char *reg);

/* Tratamento de recursão */
void salvarFrameAtual(FILE *saida);
void restaurarFrameAtual(FILE *saida);

/* Tratamento de arrays */
int ehArraySimbolo(const char *nome);
int ehParametroArray(const char *nome);
void carregarEnderecoSimbolo(FILE *saida, const char *nome, const char *registradorDestino);
void carregarBaseArray(FILE *saida, const char *nomeArray, const char *regBase);
void carregarIndiceArray(FILE *saida, const char *indice, const char *regIndice);

/* Tradução das quádruplas */
void traduzirAritmetica(FILE *saida, Quadrupla q);
void traduzirMove(FILE *saida, Quadrupla q);
void traduzirBranch(FILE *saida, Quadrupla q);
void traduzirCall(FILE *saida, Quadrupla q);
void traduzirArray(FILE *saida, Quadrupla q);
void traduzirDeclaracao(FILE *saida, Quadrupla q);
void traduzirQuadrupla(FILE *saida, Quadrupla q);

#endif
