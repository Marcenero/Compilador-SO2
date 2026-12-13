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

extern EntradaOpcode tabela_opcodes[];
extern Label labels[MAX_LABELS];
extern int label_cont;

void gerarBinario(const char *arqEntrada, const char *arqSaida);

char *trim_binario(char *str);
void remove_comentario(char *linha);
int tokenize(char *linha, char *tokens[]);

int encontra_opcode(const char *nome);
int parse_registrador(const char *token);
int parse_valor_ou_label(const char *token);
int parse_branch_imediato(const char *token, int pc_atual);

void add_label(const char *nome, int endereco);
int encontra_label(const char *nome);

int is_fmt1(const char *op);
int is_fmt2(const char *op);
int is_fmt3(const char *op);
int is_fmt4(const char *op);
int is_fmt5(const char *op);

uint32_t encode_fmt1(int opcode, int rd, int rs, int rt);
uint32_t encode_fmt2(int opcode, int rd, int rs, int imm14);
uint32_t encode_fmt3(int opcode, int rs, int rt, int imm14);
uint32_t encode_fmt4(int opcode, int reg, int imm20);
uint32_t encode_fmt5(int opcode, int imm26);

int check_imm14(int valor);
int check_imm20(int valor);
int check_imm26(int valor);

void print_binario32(FILE *out, uint32_t valor);
void first_pass(const char *arquivo);
uint32_t encode_instrucao(char *tokens[], int cont, int pc_atual);
void second_pass(const char *arq_entrada, const char *arq_saida);

#endif