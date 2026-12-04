
%{
#include <stdio.h>
#include <stdlib.h>

int yylex(void);
void yyerror(const char *message);

extern int yylineno;

%}

%define parse.error verbose

%token CLASS PUBLIC STATIC VOID
%token INT FLOAT_TYPE CHAR BOOLEAN STRING
%token IF ELSE WHILE TRUE FALSE
%token PRINTLN

%token IDENTIFIER NUMBER FLOAT_NUMBER
%token PLUS MINUS MULTIPLY DIVIDE MODULO ASSIGN

%token EQUAL NOT_EQUAL
%token LESS_THAN GREATER_THAN
%token LESS_EQUAL GREATER_EQUAL

%token LPAREN RPAREN
%token LBRACE RBRACE
%token LBRACKET RBRACKET
%token SEMICOLON COMMA
%token INVALID

%left EQUAL NOT_EQUAL LESS_THAN GREATER_THAN
%left LESS_EQUAL GREATER_EQUAL
%left PLUS MINUS
%left MULTIPLY DIVIDE MODULO

%start program

%%

program:
    CLASS IDENTIFIER LBRACE
    PUBLIC STATIC VOID IDENTIFIER
    LPAREN STRING LBRACKET RBRACKET IDENTIFIER RPAREN
    LBRACE statements RBRACE
    RBRACE
    {
        printf("\nSyntax Analysis Successful!\n");
    }
    ;

statements:
      /* empty */
    | statements statement
    ;

statement:
      declaration
    | assignment
    | print_statement
    | if_statement
    | while_statement
    ;

declaration:
      data_type IDENTIFIER SEMICOLON
    | data_type IDENTIFIER ASSIGN expression SEMICOLON
    ;

data_type:
      INT
    | FLOAT_TYPE
    | CHAR
    | BOOLEAN
    ;

assignment:
    IDENTIFIER ASSIGN expression SEMICOLON
    ;

print_statement:
    PRINTLN LPAREN expression RPAREN SEMICOLON
    ;

if_statement:
    IF LPAREN condition RPAREN
    LBRACE statements RBRACE
    |
    IF LPAREN condition RPAREN
    LBRACE statements RBRACE
    ELSE LBRACE statements RBRACE
    ;

while_statement:
    WHILE LPAREN condition RPAREN
    LBRACE statements RBRACE
    ;

condition:
    expression
    ;

expression:
      NUMBER
    | FLOAT_NUMBER
    | IDENTIFIER
    | TRUE
    | FALSE
    | LPAREN expression RPAREN
    | expression PLUS expression
    | expression MINUS expression
    | expression MULTIPLY expression
    | expression DIVIDE expression
    | expression MODULO expression
    | expression EQUAL expression
    | expression NOT_EQUAL expression
    | expression LESS_THAN expression
    | expression GREATER_THAN expression
    | expression LESS_EQUAL expression
    | expression GREATER_EQUAL expression
    ;

%%

void yyerror(const char *message)
{
    fprintf(stderr, "Syntax Error at line %d: %s\n",
            yylineno, message);
}

int main(void)
{
    printf("\n===== JAVA SYNTAX ANALYSIS =====\n");

    if (yyparse() == 0)
    {
        printf("Program is syntactically valid.\n");
        return 0;
    }

    printf("Program contains syntax errors.\n");
    return 1;
}
