%{
#include <stdio.h>
#include <stdlib.h>

int yylex(void);
int yyerror(const char *s);
%}

%token INT FLOAT CHAR IF ELSE WHILE RETURN PRINT
%token ID NUMBER FLOAT_NUMBER
%token EQ NE LE GE

%nonassoc IFX
%nonassoc ELSE

%nonassoc EQ NE '<' '>' LE GE
%left '+' '-'
%left '*' '/' '%'

%%

program:
    statements
    ;

statements:
    statements statement
    | statement
    ;

statement:
    declaration ';'
    | assignment ';'
    | print_statement ';'
    | if_statement
    | while_statement
    | compound_statement
    ;

compound_statement:
    '{' statements '}'
    ;

if_statement:
    IF '(' expression ')' statement %prec IFX
    | IF '(' expression ')' statement ELSE statement
    ;

while_statement:
    WHILE '(' expression ')' statement
    ;

declaration:
    INT ID
    | INT ID '=' expression
    | FLOAT ID
    | FLOAT ID '=' expression
    | CHAR ID
    ;

assignment:
    ID '=' expression
    ;

print_statement:
    PRINT '(' expression ')'
    ;

expression:
    NUMBER
    | FLOAT_NUMBER
    | ID
    | expression '+' expression
    | expression '-' expression
    | expression '*' expression
    | expression '/' expression
    | expression '%' expression
    | expression '<' expression
    | expression '>' expression
    | expression LE expression
    | expression GE expression
    | expression EQ expression
    | expression NE expression
    | '(' expression ')'
    ;

%%

int yyerror(const char *s)
{
    printf("Syntax Error: %s\n", s);
    return 0;
}

int main()
{
    printf("Enter C code:\n");

    if (yyparse() == 0)
        printf("Syntax is correct!\n");

    return 0;
}