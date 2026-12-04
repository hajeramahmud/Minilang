%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../common/symbol_table.h"

int yylex(void);
int yyerror(const char *s);
%}

%union {
    char name[50];
    int type;
}

%token INT FLOAT CHAR IF ELSE WHILE RETURN PRINT
%token <name> ID
%token NUMBER FLOAT_NUMBER
%token EQ NE LE GE

%type <type> expression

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
    '{'
    {
        enter_scope();
    }
    statements
    '}'
    {
        exit_scope();
    }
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
    {
        if (!insert_symbol($2, "int")) {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
    }
    | INT ID '=' expression
    {
        if (!insert_symbol($2, "int")) {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
        else if ($4 == 2)
            printf("Semantic Warning: Float value assigned to int variable %s\n", $2);
    }
    | FLOAT ID
    {
        if (!insert_symbol($2, "float"))
        {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
    }
    | FLOAT ID '=' expression
    {
        if (!insert_symbol($2, "float"))
        {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
    }
    | CHAR ID
    {
        if (!insert_symbol($2, "char"))
        {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
    }
    ;

assignment:
    ID '=' expression
    {
        const char *var_type = get_symbol_type($1);

        if (var_type == NULL) {
            printf("Semantic Error: Undeclared variable %s\n", $1);
            semantic_error_count++;
        }
        else if (strcmp(var_type, "int") == 0 && $3 == 2)
            printf("Semantic Warning: Float value assigned to int variable %s\n", $1);
    }
    ;

print_statement:
    PRINT '(' expression ')'
    ;

expression:
    NUMBER
    {
        $$ = 1;
    }
    | FLOAT_NUMBER
    {
        $$ = 2;
    }
    | ID
    {
        const char *t = get_symbol_type($1);

        if (t == NULL) {
            printf("Semantic Error: Undeclared variable %s\n", $1);
            semantic_error_count++;
            $$ = 0;
        }
        else if (strcmp(t, "float") == 0)
            $$ = 2;
        else
            $$ = 1;
    }
    | expression '+' expression
    {
        $$ = ($1 == 2 || $3 == 2) ? 2 : 1;
    }
    | expression '-' expression
    {
        $$ = ($1 == 2 || $3 == 2) ? 2 : 1;
    }
    | expression '*' expression
    {
        $$ = ($1 == 2 || $3 == 2) ? 2 : 1;
    }
    | expression '/' expression
    {
        $$ = ($1 == 2 || $3 == 2) ? 2 : 1;
    }
    | expression '%' expression
    {
        $$ = 1;
    }
    | expression '<' expression { $$ = 1; }
    | expression '>' expression { $$ = 1; }
    | expression LE expression { $$ = 1; }
    | expression GE expression { $$ = 1; }
    | expression EQ expression { $$ = 1; }
    | expression NE expression { $$ = 1; }
    | '(' expression ')'
    {
        $$ = $2;
    }
    ;

%%

int yyerror(const char *s)
{
    printf("Syntax Error: %s\n", s);
    return 0;
}

int main()
{
    init_symbol_table();

    printf("Enter C code:\n");

    if (yyparse() == 0) {
        printf("Syntax is correct!\n");

        if (semantic_error_count > 0)
            printf("Total Semantic Errors: %d\n", semantic_error_count);
        else
            printf("Semantic Analysis: Passed!\n");
    }

    return 0;
}