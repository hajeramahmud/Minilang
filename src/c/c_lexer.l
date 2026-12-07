%{
#include <stdio.h>
#include <string.h>
#include "c_parser.tab.h"
%}

%option noyywrap

DIGIT   [0-9]
LETTER  [a-zA-Z_]
ID      {LETTER}({LETTER}|{DIGIT})*

%%

"int"       { return INT; }
"float"     { return FLOAT; }
"char"      { return CHAR; }
"if"        { return IF; }
"else"      { return ELSE; }
"while"     { return WHILE; }
"return"    { return RETURN; }
"print"     { return PRINT; }

"=="        { return EQ; }
"!="        { return NE; }
"<="        { return LE; }
">="        { return GE; }

"&&"        { return AND; }
"||"        { return OR; }

{DIGIT}+"."{DIGIT}+ {
    strcpy(yylval.name, yytext);
    return FLOAT_NUMBER;
}

{DIGIT}+ {
    strcpy(yylval.name, yytext);
    return NUMBER;
}

{ID} {
    strcpy(yylval.name, yytext);
    return ID;
}

[+\-*/%<>=;(),{}] {
    return yytext[0];
}

"//".* {
    /* Ignore comments */
}

[ \t\r\n]+ {
    /* Ignore whitespace */
}

\032 {
    return 0;
}

. {
    printf("LEXICAL ERROR: %s\n", yytext);
    return yytext[0];
}

%%