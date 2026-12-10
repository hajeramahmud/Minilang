
%{
#include "cpp_parser.tab.hpp"
#include <cstdlib>
#include <cstring>
#include <iostream>
%}

%option noyywrap
%option yylineno

DIGIT       [0-9]
LETTER      [a-zA-Z_]
IDENTIFIER  {LETTER}({LETTER}|{DIGIT})*

%%

"int"           { return INT; }
"float"         { return FLOAT; }
"double"        { return FLOAT; }
"print"         { return PRINT; }
"if"            { return IF; }
"else"          { return ELSE; }
"while"         { return WHILE; }
"class"         { return CLASS; }

{DIGIT}+"."{DIGIT}+ {
    yylval.text = new std::string(yytext);
    return FLOAT_NUMBER;
}

{DIGIT}+ {
    yylval.text = new std::string(yytext);
    return NUMBER;
}

{IDENTIFIER} {
    yylval.text = new std::string(yytext);
    return ID;
}

[+\-*/=<>;(),{}\[\]] {
    return yytext[0];
}

"//".* {
}

[ \t\r\n]+ {
}

. {
    std::cerr << "Lexical Error at line "
              << yylineno << ": unexpected character "
              << yytext << "\n";
    return INVALID;
}

%%

