%option noyywrap
%option yylineno

%{
    #include <stdio.h>
    #include <stdlib.h>
    #include <string.h>
    #include <errno.h>
    
    #define YY_DECL int yylex()
    
    #include "cminus.tab.h"
    int erro_lexico;
%}

%x COMMENT

%%

[ \t\r]+           ; /* ignorar espaços, tabs */
\n                 ; /* ignorar quebras de linha */

"/*"               { BEGIN(COMMENT); }
<COMMENT>"*/"      { BEGIN(INITIAL); }
<COMMENT>\n        ;
<COMMENT>.         ;
<COMMENT><<EOF>>   { fprintf(stderr, "ERRO LEXICO: 'comentario nao fechado' - LINHA: %d\n", yylineno); erro_lexico = 1; return 0; }

"//".*             ; /* comentários de linha única */

"else"             { return ELSE; }
"if"               { return IF; }
"int"              { return INT; }
"return"           { return RETURN; }
"void"             { return VOID; }
"while"            { return WHILE; }

[a-zA-Z][a-zA-Z0-9]* { 
    if (yyleng >= MAX_CAMPO) {
        fprintf(stderr, "ERRO LEXICO: identificador muito longo - LINHA: %d\n", yylineno);
        erro_lexico = 1;
        return 0;
    }
    yylval.id = strdup(yytext); 
    if (!yylval.id) {
        fprintf(stderr, "ERRO LEXICO: memoria insuficiente - LINHA: %d\n", yylineno);
        erro_lexico = 1;
        return 0;
    }
    return ID; 
}

[0-9]+             {
    errno = 0;
    unsigned long long valor = strtoull(yytext, NULL, 10);
    if (errno == ERANGE || valor > UINT32_MAX) {
        fprintf(stderr, "ERRO LEXICO: literal fora de 32 bits: %s - LINHA: %d\n", yytext, yylineno);
        erro_lexico = 1;
        valor = 0;
    }
    yylval.ival = (uint32_t)valor;
    return NUM; 
}

"<="               { return LE; }
"<"                { return LT; }
">"                { return GT; }
">="               { return GE; }
"=="               { return EQ; }
"!="               { return NE; }

"="                { return ASSIGN; }
";"                { return SEMI; }
","                { return COMMA; }

"("                { return LPAREN; }
")"                { return RPAREN; }
"["                { return LBRACK; }
"]"                { return RBRACK; }
"{"                { return LBRACE; }
"}"                { return RBRACE; }

"+"                { return PLUS; }
"-"                { return MINUS; }
"*"                { return TIMES; }
"/"                { return DIVIDE; }
"%"                { return MOD; }

.                  {
    fprintf(stderr, "ERRO LEXICO:    caractere nao reconhecido: '%s' - LINHA: %d\n", yytext, yylineno);
    erro_lexico = 1;
}

%%
