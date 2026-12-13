#include "code_generator.h"
#include "cminus.tab.h"
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <inttypes.h>

/* Contadores globais para temporários e labels */
static int contadorTemporarios = 0;
static int contadorLabels = 0;

/* Arquivo de saída do código intermediário */
static FILE *arquivoSaida = NULL;
static int erroGeracao;

static char* gerarExpressao(TreeNode* no);
static void gerarComando(TreeNode* no);
static void gerarComandoExpressao(TreeNode* no);
static void gerarDesvioCondicional(TreeNode* cond, const char* labelVerdadeiro, const char* labelFalso);
static void gerarDesvioCondicionalInverso(TreeNode* cond, const char* labelFalso);
static int comandoTerminaEmReturn(TreeNode *no);

static char *nomeVariavel(TreeNode *no) {
    Simbolo *s = no->kind.var.simbolo;
    return s ? s->nomeIR : no->kind.var.attr.name;
}

static const char *branchRelacional(int op) {
    switch (op) {
        case EQ: return "BEQ";
        case NE: return "BNE";
        case LT: return "BLT";
        case LE: return "BLE";
        case GT: return "BGT";
        case GE: return "BGE";
        default: return NULL;
    }
}

/* Funções auxiliares */
static char* novoTemporario(void) {
    char* nomeTemp = (char*)malloc(24);
    sprintf(nomeTemp, "@%d", contadorTemporarios++);
    return nomeTemp;
}

static char* novoLabel(void) {
    char* nomeLabel = (char*)malloc(24);
    sprintf(nomeLabel, "_L%d", contadorLabels++);
    return nomeLabel;
}

static int temEfeito(TreeNode *no) {
    if (!no) return 0;
    if (no->nodekind == EXPK && (no->kind.exp == CALLK || no->kind.exp == ASSIGNK))
        return 1;
    for (int i = 0; i < MAXCHILDREN; ++i)
        if (temEfeito(no->child[i]))
            return 1;
    return 0;
}

static char *fixarValor(TreeNode *no, char *valor) {
    if (no->nodekind != VARK || no->type != TYPE_INT || no->child[0])
        return valor;
    Simbolo *s = no->kind.var.simbolo;
    /* Escalares locais são restaurados pelo chamador. Globais podem
     * mudar em chamadas posteriores da mesma expressão. */
    if (s && strcmp(s->categoria_nome, "VAR_GLOBAL") != 0)
        return valor;
    char *temp = novoTemporario();
    fprintf(arquivoSaida, "(MOVE, %s, %s, _)\n", temp, valor);
    return temp;
}

static char *gerarChamada(TreeNode *no, int usaRetorno) {
    char *args[16];
    int total = 0;
    for (TreeNode *arg = no->child[0]; arg; arg = arg->sibling) {
        if (total == (int)(sizeof(args) / sizeof(args[0]))) {
            fprintf(stderr, "ERRO IR: excesso de argumentos na linha %d.\n", no->lineno);
            erroGeracao = 1;
            return "0";
        }
        char *valor = gerarExpressao(arg);
        for (TreeNode *seguinte = arg->sibling; seguinte; seguinte = seguinte->sibling) {
            if (temEfeito(seguinte)) {
                valor = fixarValor(arg, valor);
                break;
            }
        }
        args[total++] = valor;
    }
    /* As chamadas internas terminam antes do grupo ARG da chamada externa. */
    for (int i = 0; i < total; ++i)
        fprintf(arquivoSaida, "(ARG, %s, _, _)\n", args[i]);
    char *res = usaRetorno ? novoTemporario() : "_";
    fprintf(arquivoSaida, "(CALL, %s, %s, %d)\n", res, no->kind.var.attr.name, total);
    return res;
}

static const char * nomeTipoStmt(int stmtKind) {
    switch (stmtKind) {
        case INTEGERK: return "int";
        case VOIDK: return "void";
        default: return "?";
    }
}

static void emitirDeclaracao(const char *classe, const char *tipo, TreeNode *varNode) {
    if (varNode == NULL || varNode->nodekind != VARK) return;
    
    if (varNode->kind.var.varKind == KIND_ARRAY) {
        if (strcmp(classe, "GLOBAL") == 0) {
            classe = "GLOBAL_ARRAY";
        }
        else if (strcmp(classe, "LOCAL") == 0) {
            classe = "LOCAL_ARRAY";
        }
        else if (strcmp(classe, "PARAM") == 0) {
            classe = "PARAM_ARRAY";
        }

        if (varNode->child[0] != NULL) {
            /* Array com tamanho explícito */
            fprintf(arquivoSaida, "(%s, %s, %s, %" PRIu32 ")\n", classe, tipo, nomeVariavel(varNode), varNode->child[0]->kind.var.attr.val);
        }
        else {
            fprintf(arquivoSaida, "(%s, %s, %s, _)\n", classe, tipo, nomeVariavel(varNode));
        }
    }
    else {
        fprintf(arquivoSaida, "(%s, %s, %s, _)\n", classe, tipo, nomeVariavel(varNode));
    }
}

static void emitirParametros(TreeNode *listaParametros) {
    TreeNode *parametro = listaParametros;

    while (parametro != NULL) {
        if (parametro->nodekind == STMTK && parametro->child[0] != NULL) {
            const char *tipo = nomeTipoStmt(parametro->kind.stmt);
            TreeNode *varNode = parametro->child[0];
            emitirDeclaracao("PARAM", tipo, varNode);
        }

        parametro = parametro->sibling;
    }
}

static void emitirDeclaracoesLocais(TreeNode *listaDeclaracoes) {
    TreeNode *declaracao = listaDeclaracoes;

    while (declaracao != NULL) {
        if (declaracao->nodekind == STMTK && (declaracao->kind.stmt == INTEGERK || declaracao->kind.stmt == VOIDK) && declaracao->child[0] != NULL && declaracao->child[0]->nodekind == VARK) {
            TreeNode *varNode = declaracao->child[0];

            if (varNode->kind.var.varKind != KIND_FUNC) {
                const char *tipo = nomeTipoStmt(declaracao->kind.stmt);
                emitirDeclaracao("LOCAL", tipo, varNode);
            }
        }

        declaracao = declaracao->sibling;
    }
}

/* Funções principais */
/* Gera código para expressões e retorna o temporário onde o resultado está armazenado */
static char* gerarExpressao(TreeNode* no) {
    char* temp;
    char* esquerda;
    char* direita;
    char* operador;

    if (no == NULL)
        return NULL;

    if (no->nodekind == EXPK) {
        switch (no->kind.exp) {
            case CONSTK:;
                char *valorConst = (char *)malloc(16 * sizeof(char));
                sprintf(valorConst, "%" PRIu32, no->kind.var.attr.val);

                return valorConst;

            case IDK:
                return no->kind.var.attr.name;

            case OPK:
                esquerda = gerarExpressao(no->child[0]);
                if (temEfeito(no->child[1]))
                    esquerda = fixarValor(no->child[0], esquerda);
                direita = gerarExpressao(no->child[1]);
                temp = novoTemporario();
                const char *branch = branchRelacional(no->op);
                if (branch) {
                    char *verdadeiro = novoLabel(), *fim = novoLabel();
                    fprintf(arquivoSaida, "(%s, %s, %s, %s)\n", branch, esquerda, direita, verdadeiro);
                    fprintf(arquivoSaida, "(MOVE, %s, 0, _)\n(GOTO, %s, _, _)\n", temp, fim);
                    fprintf(arquivoSaida, "(LABEL, %s, _, _)\n(MOVE, %s, 1, _)\n", verdadeiro, temp);
                    fprintf(arquivoSaida, "(LABEL, %s, _, _)\n", fim);
                    return temp;
                }

                switch (no->op) {
                    case PLUS:    operador = "ADD"; break;
                    case MINUS:   operador = "SUB"; break;
                    case TIMES:   operador = "MULT"; break;
                    case DIVIDE:  operador = "DIV"; break;
                    case MOD:     operador = "MOD"; break;
                    default:
                        fprintf(stderr, "ERRO IR: operador nao suportado na linha %d.\n", no->lineno);
                        erroGeracao = 1;
                        return "0";
                }

                fprintf(arquivoSaida, "(%s, %s, %s, %s)\n", operador, temp, esquerda, direita);
                return temp;

            case CALLK: return gerarChamada(no, 1);

            case ASSIGNK:
                fprintf(stderr, "ERRO IR: atribuicao usada como valor na linha %d.\n", no->lineno);
                erroGeracao = 1;
                return "0";

            default:
                fprintf(stderr, "ERRO IR: expressao nao suportada na linha %d.\n", no->lineno);
                erroGeracao = 1;
                return "0";
        }
    }
    else if (no->nodekind == VARK) {
        /* Acesso a variável ou array */
        if (no->kind.var.varKind == KIND_ARRAY && no->child[0] != NULL) {
            /* Acesso a array com índice */
            char* indice = gerarExpressao(no->child[0]);
            temp = novoTemporario();
            fprintf(arquivoSaida, "(LOAD_ARRAY, %s, %s, %s)\n", temp, nomeVariavel(no), indice);
            return temp;
        }
        else {
            /* Variável simples */
            return nomeVariavel(no);
        }
    }

    return NULL;
}

/* Gera código para comandos (statements) */
static void gerarComando(TreeNode* no) {
    char* valor;

    if (no == NULL)
        return;

    if (no->nodekind == STMTK) {
        switch (no->kind.stmt) {
            case IFK: /* if ou if-else */
                if (no->child[2] == NULL) {
                    char *labelFimIf = novoLabel();

                    gerarDesvioCondicionalInverso(no->child[0], labelFimIf);
                    gerarComando(no->child[1]);
                    fprintf(arquivoSaida, "(LABEL, %s, _, _)\n", labelFimIf);
                }
                else { /* no->child[2] != NULL */
                    char *labelThen = novoLabel();
                    char *labelElse = novoLabel();
                    char *labelFim = novoLabel();

                    int thenRetorna = comandoTerminaEmReturn(no->child[1]);
                    int elseRetorna = comandoTerminaEmReturn(no->child[2]);

                    gerarDesvioCondicional(no->child[0], labelThen, labelElse);

                    fprintf(arquivoSaida, "(LABEL, %s, _, _)\n", labelThen);
                    gerarComando(no->child[1]);

                    if (!thenRetorna) {
                        fprintf(arquivoSaida, "(GOTO, %s, _, _)\n", labelFim);
                    }

                    fprintf(arquivoSaida, "(LABEL, %s, _, _)\n", labelElse);
                    gerarComando(no->child[2]);

                    if (!thenRetorna || !elseRetorna) {
                        fprintf(arquivoSaida, "(LABEL, %s, _, _)\n", labelFim);
                    }
                }

                break;

            case WHILEK: ; /* Loop while */
                char* labelInicio = novoLabel();
                char* labelCorpo = novoLabel();
                char *labelFim = novoLabel();

                fprintf(arquivoSaida, "(LABEL, %s, _, _)\n", labelInicio);

                gerarDesvioCondicional(no->child[0], labelCorpo, labelFim);

                fprintf(arquivoSaida, "(LABEL, %s, _, _)\n", labelCorpo);
                gerarComando(no->child[1]);
                fprintf(arquivoSaida, "(GOTO, %s, _, _)\n", labelInicio);
                fprintf(arquivoSaida, "(LABEL, %s, _, _)\n", labelFim);
                break;

            case RETURNK: /* Return */
                if (no->child[0] != NULL) {
                    valor = gerarExpressao(no->child[0]);
                    fprintf(arquivoSaida, "(RETURN, %s, _, _)\n", valor);
                } 
                else {
                    fprintf(arquivoSaida, "(RETURN, _, _, _)\n");
                }
                break;

            case COMPK: /* child[0] = declarações locais, child[1] = comandos */
                if (no->child[0] != NULL) {
                    emitirDeclaracoesLocais(no->child[0]);
                }

                if (no->child[1] != NULL) {
                    TreeNode* comando = no->child[1];
                    while (comando != NULL) {
                        if (comando->nodekind == STMTK) {
                            gerarComando(comando);
                        } 
                        else if (comando->nodekind == EXPK) {
                            gerarComandoExpressao(comando);
                        }

                        comando = comando->sibling;
                    }
                }
                break;

            /* INTEGERK e VOIDK possuem a mesma lógica de declaração */
            case INTEGERK:
            case VOIDK:
                /* Declarações de variáveis ou funções */
                if (no->child[0] != NULL && no->child[0]->nodekind == VARK) {
                    TreeNode* noIdentificador = no->child[0];
                    const char *tipo = nomeTipoStmt(no->kind.stmt);

                    if (noIdentificador->kind.var.varKind == KIND_FUNC) {
                        /* Declaração de função */
                        char* tipofunc = (no->kind.stmt == INTEGERK) ? "int" : "void";
                        fprintf(arquivoSaida, "(FUNC, %s, %s, _)\n", tipofunc, noIdentificador->kind.var.attr.name);

                        /* Processa parâmetros (child[0] do nó de função) */
                        if (noIdentificador->child[0] != NULL) {
                            emitirParametros(noIdentificador->child[0]);
                        }

                        /* Processa corpo da função (child[1] do nó de função) */
                        if (noIdentificador->child[1] != NULL) {
                            gerarComando(noIdentificador->child[1]);
                        }

                        fprintf(arquivoSaida, "(END_FUNC, _, _, _)\n");
                    } 
                    else { /* Declaração fora de função é global */
                        emitirDeclaracao("GLOBAL", tipo, noIdentificador);
                    }
                }
                break;

            default:
                break;
        }
    } 
    else if (no->nodekind == EXPK) {
        gerarComandoExpressao(no);
    }
}

/* Gera código para expressões usadas como comandos (ex: atribuição, chamada de função) */
static void gerarComandoExpressao(TreeNode* no) {
    char* valor;

    if (no == NULL)
        return;

    if (no->nodekind == EXPK) {
        switch (no->kind.exp) {
            case ASSIGNK:
                if (no->child[0] != NULL && no->child[1] != NULL) {
                    valor = gerarExpressao(no->child[1]);

                    if (no->child[0]->nodekind == VARK) {
                        if (no->child[0]->kind.var.varKind == KIND_ARRAY &&
                            no->child[0]->child[0] != NULL) {
                            if (temEfeito(no->child[0]->child[0]))
                                valor = fixarValor(no->child[1], valor);
                            char* indice = gerarExpressao(no->child[0]->child[0]);
                            fprintf(arquivoSaida, "(STORE_ARRAY, %s, %s, %s)\n", nomeVariavel(no->child[0]), indice, valor);
                        } 
                        else {
                            fprintf(arquivoSaida, "(MOVE, %s, %s, _)\n", nomeVariavel(no->child[0]), valor);
                        }
                    }
                }
                break;

            case CALLK:
                gerarChamada(no, 0);
                break;

            default:
                gerarExpressao(no);
                break;
        }
    }
}

/* Gera código para desvios condicionais */
static void gerarDesvioCondicional(TreeNode* cond, const char* labelVerdadeiro, const char* labelFalso) {
    char *esquerda;
    char *direita;
    char *opBranch = NULL;

    if (cond == NULL) return;

    if (cond->nodekind == EXPK && cond->kind.exp == OPK && branchRelacional(cond->op)) {
        esquerda = gerarExpressao(cond->child[0]);
        if (temEfeito(cond->child[1]))
            esquerda = fixarValor(cond->child[0], esquerda);
        direita = gerarExpressao(cond->child[1]);

        switch (cond->op) {
            case EQ: opBranch = "BEQ"; break;
            case NE: opBranch = "BNE"; break;
            case LT: opBranch = "BLT"; break;
            case LE: opBranch = "BLE"; break;
            case GT: opBranch = "BGT"; break;
            case GE: opBranch = "BGE"; break;
            default: break;
        }

        if (opBranch != NULL) {
            fprintf(arquivoSaida, "(%s, %s, %s, %s)\n", opBranch, esquerda, direita, labelVerdadeiro);
            fprintf(arquivoSaida, "(GOTO, %s, _, _)\n", labelFalso);

            return;
        }
    }

    /* fallback: condição geral tratada como != 0 */
    esquerda = gerarExpressao(cond);
    fprintf(arquivoSaida, "(BNE, %s, 0, %s)\n", esquerda, labelVerdadeiro);
    fprintf(arquivoSaida, "(GOTO, %s, _, _)\n", labelFalso);
}


static void gerarDesvioCondicionalInverso(TreeNode* cond, const char* labelFalso) {
    char *esquerda;
    char *direita;
    char *opBranch = NULL;

    if (cond == NULL) return;

    if (cond->nodekind == EXPK && cond->kind.exp == OPK && branchRelacional(cond->op)) {
        esquerda = gerarExpressao(cond->child[0]);
        if (temEfeito(cond->child[1]))
            esquerda = fixarValor(cond->child[0], esquerda);
        direita = gerarExpressao(cond->child[1]);

        switch (cond->op) {
            case EQ: opBranch = "BNE"; break;
            case NE: opBranch = "BEQ"; break;
            case LT: opBranch = "BGE"; break;
            case LE: opBranch = "BGT"; break;
            case GT: opBranch = "BLE"; break;
            case GE: opBranch = "BLT"; break;
            default: break;
        }

        if (opBranch != NULL) {
            fprintf(arquivoSaida, "(%s, %s, %s, %s)\n", opBranch, esquerda, direita, labelFalso);
            return;
        }
    }

    /* fallback: se cond == 0, desvia para falso */
    esquerda = gerarExpressao(cond);
    fprintf(arquivoSaida, "(BEQ, %s, 0, %s)\n", esquerda, labelFalso);
}

/* Função auxiliar para checar se função termina em RETURN */
static int comandoTerminaEmReturn(TreeNode *no) {
    if (no == NULL) return 0;

    if (no->nodekind == STMTK) {
        if (no->kind.stmt == RETURNK) {
            return 1;
        }

        if (no->kind.stmt == COMPK && no->child[1] != NULL) {
            TreeNode *comando = no->child[1];

            while (comando->sibling != NULL) {
                comando = comando->sibling;
            }

            if (comando->nodekind == STMTK && comando->kind.stmt == RETURNK) {
                return 1;
            }
        }
    }

    return 0;
}

/* Percorre a árvore sintática gerando código */
static void percorrerArvore(TreeNode* no) {
    while (no != NULL) {
        if (no->nodekind == STMTK) {
            gerarComando(no);
        } 
        else if (no->nodekind == EXPK) {
            gerarComandoExpressao(no);
        }
        no = no->sibling;
    }
}

int codeGen(TreeNode* arvoreSintatica) {
    contadorTemporarios = contadorLabels = erroGeracao = 0;
    arquivoSaida = fopen("codigo_intermediario.txt", "w");

    if (arquivoSaida == NULL) {
        fprintf(stderr, "Erro ao criar o arquivo codigo_intermediario.txt\n");
        return 1;
    }

    fprintf(arquivoSaida, "*** CODIGO INTERMEDIARIO QUADRUPLAS ***\n\n");
    percorrerArvore(arvoreSintatica);
    fprintf(arquivoSaida, "\n******************************************\n");

    int erroEscrita = ferror(arquivoSaida);
    erroEscrita |= fclose(arquivoSaida) != 0;
    arquivoSaida = NULL;
    if (erroEscrita)
        fprintf(stderr, "ERRO IR: falha na escrita de codigo_intermediario.txt.\n");
    return erroGeracao || erroEscrita;
}
