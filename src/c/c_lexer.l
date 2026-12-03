%{
#include <stdio.h>
%}

%option noyywrap

DIGIT   [0-9]
LETTER  [a-zA-Z_]
ID      {LETTER}({LETTER}|{DIGIT})*

%%

"int"       { printf("KEYWORD: %s\n", yytext); }
"float"     { printf("KEYWORD: %s\n", yytext); }
"char"      { printf("KEYWORD: %s\n", yytext); }
"if"        { printf("KEYWORD: %s\n", yytext); }
"else"      { printf("KEYWORD: %s\n", yytext); }
"while"     { printf("KEYWORD: %s\n", yytext); }
"return"    { printf("KEYWORD: %s\n", yytext); }
"main"      { printf("KEYWORD: %s\n", yytext); }
"print"     { printf("KEYWORD: %s\n", yytext); }

"=="|"!="|"<="|">="  { printf("RELATIONAL OPERATOR: %s\n", yytext); }

"+"|"-"|"*"|"/"|"%"  { printf("ARITHMETIC OPERATOR: %s\n", yytext); }

"<"|">"|"="           { printf("OPERATOR: %s\n", yytext); }

{DIGIT}+"."{DIGIT}+   { printf("FLOAT: %s\n", yytext); }
{DIGIT}+              { printf("INTEGER: %s\n", yytext); }
{ID}                  { printf("IDENTIFIER: %s\n", yytext); }

[;(),{}]              { printf("DELIMITER: %s\n", yytext); }

"//".*                { /* Ignore single-line comments */ }
[ \t\r\n]+            { /* Ignore whitespace */ }

.                     { printf("LEXICAL ERROR: %s\n", yytext); }

%%

int main()
{
    yylex();
    return 0;
}