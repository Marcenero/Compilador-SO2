#include "geradorBinario.h"

#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <errno.h>

EntradaOpcode tabela_opcodes[] = {
    {"add",    0b000000},
    {"sub",    0b000001},
    {"mult",   0b000010},
    {"div",    0b000011},
    {"rem",    0b000100},
    {"and",    0b000101},
    {"or",     0b000110},
    {"xor",    0b000111},
    {"not",    0b001000},
    {"slt",    0b001001},

    {"addi",   0b001010},
    {"subi",   0b001011},
    {"multi",  0b001100},
    {"divi",   0b001101},
    {"andi",   0b001110},
    {"ori",    0b001111},
    {"slti",   0b010000},

    {"loadIM", 0b010001},
    {"load",   0b010010},
    {"store",  0b010011},
    {"loadI",  0b010100},
    {"storeI", 0b010101},
    {"loadD",  0b010110},
    {"storeD", 0b010111},

    {"move",   0b011000},

    {"beq",    0b011001},
    {"bne",    0b011010},
    {"bgt",    0b011011},
    {"bge",    0b011100},
    {"blt",    0b011101},
    {"ble",    0b011110},

    {"jump",   0b011111},
    {"jumpR",  0b100000},
    {"jal",    0b100001},
    {"nop",    0b100010},
    {"halt",   0b100011},
    {"in",     0b100100},
    {"out",    0b100101},
    {"syscall", 38},
    {"eret", 39},
    {"bootend", 42},
    {"bootload", 44},
    {"iniciar_usuario", 45},

    {NULL, -1}
};

//Vetor global para guardar labels e seus endereços
Label labels[MAX_LABELS];
int label_cont = 0;

void gerarBinario(const char *arqEntrada, const char *arqSaida) {
    label_cont = 0;

    first_pass(arqEntrada);
    second_pass(arqEntrada, arqSaida);

    printf("Binário gerado com sucesso: %s\n", arqSaida);
}

//Remove espaços em branco do início e do fim da linha
char *trim_binario(char *str) {
    while (isspace((unsigned char)*str)) {
        str++;
    }

    if (*str == '\0') {
        return str;
    }

    char *end = str + strlen(str) - 1;

    while (end > str && isspace((unsigned char)*end)) {
        *end = '\0';
        end--;
    }

    return str;
}

//Remove comentários do assembly
void remove_comentario(char *linha) {
    char *comentario = strchr(linha, '#');

    if (comentario != NULL) {
        *comentario = '\0';
    }

    comentario = strchr(linha, ';');

    if (comentario != NULL) {
        *comentario = '\0';
    }
}

//Quebra uma linha de assembly em tokens
int tokenize(char *linha, char *tokens[]) {
    int cont = 0;

    char *token = strtok(linha, " ");

    while (token != NULL && cont < MAX_TOKENS) {
        tokens[cont++] = token;
        token = strtok(NULL, " ");
    }

    if (token != NULL && cont > 0 &&
        (strcmp(tokens[0], "syscall") == 0 || strcmp(tokens[0], "eret") == 0 ||
         strcmp(tokens[0], "bootend") == 0 || strcmp(tokens[0], "bootload") == 0 ||
         strcmp(tokens[0], "iniciar_usuario") == 0)) return MAX_TOKENS + 1;
    return cont;
}

//Procura o opcode de uma instrução textual
int encontra_opcode(const char *nome) {
    for (int i = 0; tabela_opcodes[i].nome != NULL; i++) {
        if (strcmp(tabela_opcodes[i].nome, nome) == 0) {
            return tabela_opcodes[i].opcode;
        }
    }

    return -1;
}

//Converte um registrador textual para número
int parse_registrador(const char *token) {
    if (token[0] != 't') {
        fprintf(stderr, "Erro: registrador inválido: %s\n", token);
        exit(1);
    }

    char *end;
    long valor = strtol(token + 1, &end, 10);

    if (*end != '\0' || valor < 0 || valor > 63) {
        fprintf(stderr, "Erro: registrador fora do intervalo t0..t63: %s\n", token);
        exit(1);
    }

    return (int)valor;
}

//Adiciona um label na tabela de labels
void add_label(const char *nome, int endereco) {
    if (label_cont >= MAX_LABELS) {
        fprintf(stderr, "Erro: limite de labels excedido.\n");
        exit(1);
    }

    for (int i = 0; i < label_cont; i++) {
        if (strcmp(labels[i].nome, nome) == 0) {
            fprintf(stderr, "Erro: label duplicado: %s\n", nome);
            exit(1);
        }
    }

    strcpy(labels[label_cont].nome, nome);
    labels[label_cont].endereco = endereco;
    label_cont++;
}

//Procura um label pelo nome e retorna seu endereço
int encontra_label(const char *nome) {
    for (int i = 0; i < label_cont; i++) {
        if (strcmp(labels[i].nome, nome) == 0) {
            return labels[i].endereco;
        }
    }

    return -1;
}

//Interpreta quando um operando pode ser número imediato ou label
int parse_valor_ou_label(const char *token) {
    char *end;
    long valor = strtol(token, &end, 10);

    if (*end == '\0') {
        return (int)valor;
    }

    int endereco_label = encontra_label(token);

    if (endereco_label < 0) {
        fprintf(stderr, "Erro: label não encontrado: %s\n", token);
        exit(1);
    }

    return endereco_label;
}

//Calcula o imediato dos branches condicionais
int parse_branch_imediato(const char *token, int pc_atual) {
    char *end;
    long valor = strtol(token, &end, 10);

    if (*end == '\0') {
        return check_imm14((int)valor);
    }

    int endereco_label = encontra_label(token);

    if (endereco_label < 0) {
        fprintf(stderr, "Erro: label não encontrado: %s\n", token);
    }

    int offset = endereco_label - (pc_atual + 1);

    return check_imm14(offset);
}

//Funções para identificar qual formato de instrução deve ser usado is_fmtX
int is_fmt1(const char *op) {
    return strcmp(op, "add") == 0 ||
           strcmp(op, "sub") == 0 ||
           strcmp(op, "mult") == 0 ||
           strcmp(op, "div") == 0 ||
           strcmp(op, "rem") == 0 ||
           strcmp(op, "and") == 0 ||
           strcmp(op, "or") == 0 ||
           strcmp(op, "xor") == 0 ||
           strcmp(op, "slt") == 0;
}

int is_fmt2(const char *op) {
    return strcmp(op, "addi") == 0 ||
           strcmp(op, "subi") == 0 ||
           strcmp(op, "multi") == 0 ||
           strcmp(op, "divi") == 0 ||
           strcmp(op, "andi") == 0 ||
           strcmp(op, "ori") == 0 ||
           strcmp(op, "not") == 0 ||
           strcmp(op, "loadIM") == 0 ||
           strcmp(op, "slti") == 0 ||
           strcmp(op, "loadI") == 0 ||
           strcmp(op, "storeI") == 0 ||
           strcmp(op, "loadD") == 0 ||
           strcmp(op, "storeD") == 0 ||
           strcmp(op, "move") == 0;
}

int is_fmt3(const char *op) {
    return strcmp(op, "beq") == 0 ||
           strcmp(op, "bne") == 0 ||
           strcmp(op, "bgt") == 0 ||
           strcmp(op, "bge") == 0 ||
           strcmp(op, "blt") == 0 ||
           strcmp(op, "ble") == 0;
}

int is_fmt4(const char *op) {
    return strcmp(op, "load") == 0 ||
           strcmp(op, "store") == 0 ||
           strcmp(op, "jumpR") == 0 ||
           strcmp(op, "in") == 0 ||
           strcmp(op, "out") == 0;
}

int is_fmt5(const char *op) {
    return strcmp(op, "jump") == 0 ||
           strcmp(op, "jal") == 0 ||
           strcmp(op, "halt") == 0 ||
           strcmp(op, "nop") == 0;
}

//Funções para montar a instrução de 32 bits encode_fmtX
//uint32_t é usado porque a instrução final tem 32 bits
uint32_t encode_fmt1(int opcode, int rd, int rs, int rt) {
    return ((uint32_t)opcode << 26) |
           ((uint32_t)rd     << 20) |
           ((uint32_t)rs     << 14) |
           ((uint32_t)rt     << 8);
}

uint32_t encode_fmt2(int opcode, int rd, int rs, int imm14) {
    return ((uint32_t)opcode << 26) |
           ((uint32_t)rd     << 20) |
           ((uint32_t)rs     << 14) |
           ((uint32_t)(imm14 & 0x3FFF));
}

uint32_t encode_fmt3(int opcode, int rs, int rt, int imm14) {
    return ((uint32_t)opcode << 26) |
           ((uint32_t)rs     << 20) |
           ((uint32_t)rt     << 14) |
           ((uint32_t)(imm14 & 0x3FFF));
}

uint32_t encode_fmt4(int opcode, int reg, int imm20) {
    return ((uint32_t)opcode << 26) |
           ((uint32_t)reg    << 20) |
           ((uint32_t)(imm20 & 0xFFFFF));
}

uint32_t encode_fmt5(int opcode, int imm26) {
    return ((uint32_t)opcode << 26) |
           ((uint32_t)(imm26 & 0x03FFFFFF));
}

//Valida se o imediato cabe em 14 bits sem sinal
int check_imm14(int value) {
    if (value < 0 || value > 0x3FFF) {
        fprintf(stderr, "Erro: imediato fora de 14 bits: %d\n", value);
        exit(1);
    }

    return value;
}

//Valida se o imediato/endereço cabe em 20 bits sem sinal
int check_imm20(int value) {
    if (value < 0 || value > 0xFFFFF) {
        fprintf(stderr, "Erro: imediato fora de 20 bits: %d\n", value);
        exit(1);
    }

    return value;
}

//Valida se o imediato/endereço cabe em 26 bits sem sinal
int check_imm26(int value) {
    if (value < 0 || value > 0x03FFFFFF) {
        fprintf(stderr, "Erro: imediato fora de 26 bits: %d\n", value);
        exit(1);
    }

    return value;
}

//Escreve a instrução final em formato textual binário
/*
    O laço começa do bit 31 até o bit 0 para imprimir
    da esquerda para a direita, como uma palavra de 32 bits.
*/
void print_binario32(FILE *out, uint32_t valor) {
    for (int i = 31; i >= 0; i--) {
        fputc((valor & ((uint32_t)1 << i)) ? '1' : '0', out);
    }

    fputc('\n', out);
}

/* 
    First pass:
    1 - Lê o arquivo assembly
    2 - Conta o PC de cada instrução
    3 - Guarda labels e seus endereços na tabela labels[]
*/
void first_pass(const char *arquivo) {
    FILE *arq = fopen(arquivo, "r");

    if (arq == NULL) {
        perror("Erro ao abrir arquivo de entrada");
        exit(1);
    }

    char linha[MAX_LINHA];
    int pc = 0;

    while (fgets(linha, sizeof(linha), arq)) {
        remove_comentario(linha);

        char *clean = trim_binario(linha);

        if (*clean == '\0') {
            continue;
        }

        char *dois_pontos = strchr(clean, ':');

        if (dois_pontos != NULL) {
            *dois_pontos = '\0';

            char *label_nome = trim_binario(clean);
            add_label(label_nome, pc);

            char *after_label = trim_binario(dois_pontos + 1);

            if (*after_label == '\0') {
                continue;
            }

            pc++;
        } 
        else {
            pc++;
        }
    }

    fclose(arq);
}

//Codifica uma única instrução
uint32_t encode_instrucao(char *tokens[], int cont, int pc_atual) {
    if (cont == 0) {
        return 0;
    }

    const char *op_nome = tokens[0];
    int opcode = encontra_opcode(op_nome);

    if (opcode < 0) {
        fprintf(stderr, "Erro: instrução desconhecida: %s\n", op_nome);
        exit(1);
    }

    if (opcode == 38 || opcode == 39 || opcode == 42 ||
        opcode == 44 || opcode == 45) {
        int sem_operando = opcode == 39 || opcode == 42;
        if (cont != (sem_operando ? 1 : 2)) {
            fprintf(stderr, "Erro: quantidade de operandos invalida para %s\n", op_nome);
            exit(1);
        }
        if (sem_operando) return encode_fmt5(opcode, 0);
        const char *p = tokens[1];
        if (!*p) {
            fprintf(stderr, "Erro: operando invalido para %s\n", op_nome);
            exit(1);
        }
        for (; *p; p++) {
            if (!isdigit((unsigned char)*p)) {
                fprintf(stderr, "Erro: operando invalido para %s: %s\n", op_nome, tokens[1]);
                exit(1);
            }
        }
        errno = 0;
        unsigned long valor = strtoul(tokens[1], NULL, 10);
        if (errno == ERANGE || valor > 0x3ffffffUL) {
            fprintf(stderr, "Erro: operando fora de 26 bits para %s: %s\n", op_nome, tokens[1]);
            exit(1);
        }
        return encode_fmt5(opcode, (int)valor);
    }

    /*
        Formato 1:
        add, sub, mult, div, rem, and, or, xor, slt

        Exemplo:
        add t2 t0 t1

        Opcode[31:26] RD[25:20] RS[19:14] RT[13:8] -[7:0]
    */
    if (is_fmt1(op_nome)) {
        if (cont != 4) {
            fprintf(stderr, "Erro: formato esperado: %s RD RS RT\n", op_nome);
            exit(1);
        }

        int rd = parse_registrador(tokens[1]);
        int rs = parse_registrador(tokens[2]);
        int rt = parse_registrador(tokens[3]);

        return encode_fmt1(opcode, rd, rs, rt);
    }

    /*
        Formato 2:
        addi, subi, multi, divi, andi, ori, slti:
            op RD RS IM

        not, move:
            op RD RS

        loadIM:
            loadIM RD IM

        loadI, storeI, loadD, storeD:
            op RD RS IM

        Opcode[31:26] RD[25:20] RS/-[19:14] IM/-[13:0]
    */
    if (is_fmt2(op_nome)) {
        int rd = 0;
        int rs = 0;
        int imm = 0;

        if (strcmp(op_nome, "loadIM") == 0) {
            if (cont != 3) {
                fprintf(stderr, "Erro: formato esperado: loadIM RD IM\n");
                exit(1);
            }

            rd = parse_registrador(tokens[1]);
            rs = 0;
            imm = parse_valor_ou_label(tokens[2]);

            return encode_fmt2(opcode, rd, rs, imm);
        }

        if (strcmp(op_nome, "not") == 0 ||
            strcmp(op_nome, "move") == 0 ||
            strcmp(op_nome, "loadI") == 0 ||
            strcmp(op_nome, "storeI") == 0) {
            if (cont != 3) {
                fprintf(stderr, "Erro: formato esperado: %s RD RS\n", op_nome);
                exit(1);
            }

            rd = parse_registrador(tokens[1]);
            rs = parse_registrador(tokens[2]);
            imm = 0;

            return encode_fmt2(opcode, rd, rs, imm);
        }

        if (cont != 4) {
            fprintf(stderr, "Erro: formato esperado: %s RD RS IM\n", op_nome);
            exit(1);
        }

        rd = parse_registrador(tokens[1]);
        rs = parse_registrador(tokens[2]);
        imm = parse_valor_ou_label(tokens[3]);

        return encode_fmt2(opcode, rd, rs, imm);
    }

    /*
        Formato 3:
        beq, bne, bgt, bge, blt, ble

        Exemplo:
        beq t0 t1 L0

        Opcode[31:26] RS[25:20] RT[19:14] IM[13:0]
    */
    if (is_fmt3(op_nome)) {
        /*
            Branches condicionais usam deslocamento relativo:
                destino = PC + 1 + imediato
        */

        if (cont != 4) {
            fprintf(stderr, "Erro: formato esperado: %s RS RT IM/LABEL\n", op_nome);
            exit(1);
        }

        int rs = parse_registrador(tokens[1]);
        int rt = parse_registrador(tokens[2]);
        int imm = parse_branch_imediato(tokens[3], pc_atual);

        return encode_fmt3(opcode, rs, rt, imm);
    }

    /*
        Formato 4:
        load, store:
            op REG END

        jumpR:
            jumpR REG

        in, out:
            in REG
            out REG

        Opcode[31:26] RD/RS[25:20] END./IM/PORTA/SWITCHES[19:0]
    */
    if (is_fmt4(op_nome)) {
        int reg = 0;
        int imm = 0;

        if (strcmp(op_nome, "jumpR") == 0) {
            if (cont != 2) {
                fprintf(stderr, "Erro: formato esperado: jumpR REG\n");
                exit(1);
            }

            reg = parse_registrador(tokens[1]);
            imm = 0;

            return encode_fmt4(opcode, reg, imm);
        }

        if (strcmp(op_nome, "load") == 0 ||
            strcmp(op_nome, "store") == 0) {
            if (cont != 3) {
                fprintf(stderr, "Erro: formato esperado: %s REG ENDERECO\n", op_nome);
                exit(1);
            }

            reg = parse_registrador(tokens[1]);
            imm = parse_valor_ou_label(tokens[2]);

            return encode_fmt4(opcode, reg, imm);
        }

        if (strcmp(op_nome, "in") == 0 ||
            strcmp(op_nome, "out") == 0) {
            if (cont != 2) {
                fprintf(stderr, "Erro: formato esperado: %s REG\n", op_nome);
                exit(1);
            }

            reg = parse_registrador(tokens[1]);
            imm = 0;

            return encode_fmt4(opcode, reg, imm);
        }
    }

    /*
        Formato 5:
        jump, jal:
            op LABEL/IM

        halt, nop:
            op

        Opcode[31:26] IM/-[25:0]
    */
    if (is_fmt5(op_nome)) {
        int imm = 0;

        if (strcmp(op_nome, "jump") == 0 ||
            strcmp(op_nome, "jal") == 0) {
            if (cont != 2) {
                fprintf(stderr, "Erro: formato esperado: %s LABEL/IM\n", op_nome);
                exit(1);
            }

            imm = parse_valor_ou_label(tokens[1]);

            return encode_fmt5(opcode, imm);
        }

        if (strcmp(op_nome, "halt") == 0 ||
            strcmp(op_nome, "nop") == 0) {
            if (cont != 1) {
                fprintf(stderr, "Erro: %s não recebe operandos\n", op_nome);
                exit(1);
            }

            imm = 0;

            return encode_fmt5(opcode, imm);
        }
    }

    fprintf(stderr, "Erro: formato não implementado para a instrução: %s\n", op_nome);
    exit(1);
}

/*
    Second pass:
    1 - Lê novamente o assembly
    2 - Quebra as instruções em tokens
    3 - Descobre opcode, registradores e imediatos
    4 - Codifica tudo em uma palavra de 32 bits usando uint32_t
    5 - Escreve os bits no arquivo de saída
*/
void second_pass(const char *arq_entrada, const char *arq_saida) {
    FILE *input = fopen(arq_entrada, "r");

    if (input == NULL) {
        perror("Erro ao abrir arquivo de entrada");
        exit(1);
    }

    FILE *output = fopen(arq_saida, "w");

    if (output == NULL) {
        perror("Erro ao abrir arquivo de saída");
        fclose(input);
        exit(1);
    }

    char linha[MAX_LINHA];
    int pc = 0;

    while (fgets(linha, sizeof(linha), input)) {
        remove_comentario(linha);

        char *clean = trim_binario(linha);

        if (*clean == '\0') {
            continue;
        }

        char *dois_pontos = strchr(clean, ':');

        if (dois_pontos != NULL) {
            char *after_label = trim_binario(dois_pontos + 1);

            if (*after_label == '\0') {
                continue;
            }

            clean = after_label;
        }

        char temp[MAX_LINHA];
        strcpy(temp, clean);

        char *tokens[MAX_TOKENS];
        int cont = tokenize(temp, tokens);

        if (cont == 0) {
            continue;
        }

        uint32_t instrucao = encode_instrucao(tokens, cont, pc);
        print_binario32(output, instrucao);

        pc++;
    }

    fclose(input);
    fclose(output);
}
