
%option noyywrap yylineno

%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "java_parser.tab.h"
%}

DIGIT       [0-9]
LETTER      [a-zA-Z_]
IDENTIFIER  {LETTER}({LETTER}|{DIGIT})*
INTEGER     {DIGIT}+
FLOAT       {DIGIT}+"."{DIGIT}+
CHAR_LITERAL \'([^\\'\n]|\\[\\'nrt])\'

%%

"class"                 { return CLASS; }
"public"                { return PUBLIC; }
"static"                { return STATIC; }
"void"                  { return VOID; }

"int"                   { return INT; }
"float"                 { return FLOAT_TYPE; }
"char"                  { return CHAR; }
"boolean"               { return BOOLEAN; }
"String"                { return STRING; }

"if"                    { return IF; }
"else"                  { return ELSE; }
"while"                 { return WHILE; }
"true"                  { return TRUE; }
"false"                 { return FALSE; }

"System.out.println"    { return PRINTLN; }

{CHAR_LITERAL} {
    yylval.text = strdup(yytext);
    return CHAR_LITERAL;
}

{FLOAT} {
    yylval.text = strdup(yytext);
    return FLOAT_NUMBER;
}

{INTEGER} {
    yylval.text = strdup(yytext);
    return NUMBER;
}

{IDENTIFIER} {
    yylval.text = strdup(yytext);
    return IDENTIFIER;
}

"=="                    { return EQUAL; }
"!="                    { return NOT_EQUAL; }
"<="                    { return LESS_EQUAL; }
">="                    { return GREATER_EQUAL; }
"<"                     { return LESS_THAN; }
">"                     { return GREATER_THAN; }

"+"                     { return PLUS; }
"-"                     { return MINUS; }
"*"                     { return MULTIPLY; }
"/"                     { return DIVIDE; }
"%"                     { return MODULO; }
"="                     { return ASSIGN; }

"("                     { return LPAREN; }
")"                     { return RPAREN; }
"{"                     { return LBRACE; }
"}"                     { return RBRACE; }
"["                     { return LBRACKET; }
"]"                     { return RBRACKET; }
"."                     { return DOT; }
";"                     { return SEMICOLON; }
","                     { return COMMA; }

[ \t\r\n]+              { /* Ignore whitespace */ }

"//"[^\n]*              { /* Ignore comments */ }

"/*"([^*]|\*+[^*/])*\*+"/" { /* Ignore block comments */ }

. {
    fprintf(stderr,
        "Lexical Error: Invalid character '%s' at line %d\n",
        yytext, yylineno);
    return INVALID;
}

%%