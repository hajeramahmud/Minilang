%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "../common/symbol_table.h"
#include "../common/tac.h"
#include "../common/optimizer.h"
#include "../common/cfg.h"
#include "c_codegen.h"

int yylex(void);
int yyerror(const char *s);

static int temp_count = 0;
static int label_count = 0;

typedef struct {
    char false_label[50];
    char end_label[50];
} IfContext;

static IfContext if_stack[50];
static int if_top = -1;

typedef struct {
    char start_label[50];
    char end_label[50];
} WhileContext;

static WhileContext while_stack[50];
static int while_top = -1;

static void new_label(char *buffer)
{
    sprintf(buffer, "L%d", ++label_count);
}

static void start_if(const char *condition)
{
    if_top++;

    if (if_top >= 50) {
        printf("Error: Too many nested if statements\n");
        exit(1);
    }

    new_label(if_stack[if_top].false_label);
    new_label(if_stack[if_top].end_label);

    add_tac("ifFalse", condition, "goto",
            if_stack[if_top].false_label);
}

static void begin_else(void)
{
    add_tac("goto", if_stack[if_top].end_label, "", "");
    add_tac("label", if_stack[if_top].false_label, "", "");
}

static void finish_if_without_else(void)
{
    add_tac("label", if_stack[if_top].false_label, "", "");
    if_top--;
}

static void finish_if_with_else(void)
{
    add_tac("label", if_stack[if_top].end_label, "", "");
    if_top--;
}

static void start_while(void)
{
    while_top++;

    if (while_top >= 50) {
        printf("Error: Too many nested while loops\n");
        exit(1);
    }

    new_label(while_stack[while_top].start_label);
    new_label(while_stack[while_top].end_label);

    add_tac("label", while_stack[while_top].start_label, "", "");
}

static void check_while_condition(const char *condition)
{
    add_tac("ifFalse", condition, "goto",
            while_stack[while_top].end_label);
}

static void finish_while(void)
{
    add_tac("goto", while_stack[while_top].start_label, "", "");
    add_tac("label", while_stack[while_top].end_label, "", "");
    while_top--;
}

%}

%union {
    char name[50];

    struct {
        char place[80];
        int type;
    } expr;
}

%token INT FLOAT CHAR IF ELSE WHILE RETURN PRINT
%token <name> ID NUMBER FLOAT_NUMBER
%token EQ NE LE GE AND OR

%type <expr> expression

%nonassoc IFX
%nonassoc ELSE

%left OR
%left AND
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

if_prefix:
    IF '(' expression ')'
    {
        start_if($3.place);
    }
    ;

if_statement:
    if_prefix compound_statement %prec IFX
    {
        finish_if_without_else();
    }
    |
    if_prefix compound_statement ELSE
    {
        begin_else();
    }
    compound_statement
    {
        finish_if_with_else();
    }
    ;

while_prefix:
    WHILE
    {
        start_while();
    }
    '(' expression ')'
    {
        check_while_condition($4.place);
    }
    ;

while_statement:
    while_prefix compound_statement
    {
        finish_while();
    }
    ;

declaration:
    INT ID
    {
        if (!insert_symbol($2, "int")) {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
    }
    |
    INT ID '=' expression
    {
        if (!insert_symbol($2, "int")) {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
        else {
            if ($4.type == 2)
                printf("Semantic Warning: Float value assigned to int variable %s\n", $2);

            add_tac(get_symbol_unique_name($2), $4.place, "", "");
        }
    }
    |
    FLOAT ID
    {
        if (!insert_symbol($2, "float")) {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
    }
    |
    FLOAT ID '=' expression
    {
        if (!insert_symbol($2, "float")) {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
        else {
            add_tac(get_symbol_unique_name($2), $4.place, "", "");
        }
    }
    |
    CHAR ID
    {
        if (!insert_symbol($2, "char")) {
            printf("Semantic Error: Duplicate variable %s\n", $2);
            semantic_error_count++;
        }
    }
    ;

assignment:
    ID '=' expression
    {
        const char *var_type = get_symbol_type($1);
        const char *unique_name = get_symbol_unique_name($1);

        if (var_type == NULL || unique_name == NULL) {
            printf("Semantic Error: Undeclared variable %s\n", $1);
            semantic_error_count++;
        }
        else {
            if (strcmp(var_type, "int") == 0 && $3.type == 2)
                printf("Semantic Warning: Float value assigned to int variable %s\n", $1);

            add_tac(unique_name, $3.place, "", "");
        }
    }
    ;

print_statement:
    PRINT '(' expression ')'
    {
        add_tac("print", $3.place, "", "");
    }
    ;

expression:
    NUMBER
    {
        strcpy($$.place, $1);
        $$.type = 1;
    }
    |
    FLOAT_NUMBER
    {
        strcpy($$.place, $1);
        $$.type = 2;
    }
    |
    ID
    {
        const char *t = get_symbol_type($1);
        const char *unique_name = get_symbol_unique_name($1);

        if (t == NULL || unique_name == NULL) {
            printf("Semantic Error: Undeclared variable %s\n", $1);
            semantic_error_count++;
            strcpy($$.place, $1);
            $$.type = 0;
        }
        else {
            strcpy($$.place, unique_name);

            if (strcmp(t, "float") == 0)
                $$.type = 2;
            else
                $$.type = 1;
        }
    }
    |
    expression '+' expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "+", $3.place);
        $$.type = ($1.type == 2 || $3.type == 2) ? 2 : 1;
    }
    |
    expression '-' expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "-", $3.place);
        $$.type = ($1.type == 2 || $3.type == 2) ? 2 : 1;
    }
    |
    expression '*' expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "*", $3.place);
        $$.type = ($1.type == 2 || $3.type == 2) ? 2 : 1;
    }
    |
    expression '/' expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "/", $3.place);
        $$.type = ($1.type == 2 || $3.type == 2) ? 2 : 1;
    }
    |
    expression '%' expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "%", $3.place);
        $$.type = 1;
    }
    |
    expression '<' expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "<", $3.place);
        $$.type = 1;
    }
    |
    expression '>' expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, ">", $3.place);
        $$.type = 1;
    }
    |
    expression LE expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "<=", $3.place);
        $$.type = 1;
    }
    |
    expression GE expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, ">=", $3.place);
        $$.type = 1;
    }
    |
    expression EQ expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "==", $3.place);
        $$.type = 1;
    }
    |
    expression NE expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "!=", $3.place);
        $$.type = 1;
    }
    |
    expression AND expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "&&", $3.place);
        $$.type = 1;
    }
    |
    expression OR expression
    {
        sprintf($$.place, "t%d", ++temp_count);
        add_tac($$.place, $1.place, "||", $3.place);
        $$.type = 1;
    }
    |
    '(' expression ')'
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
    init_tac();

    printf("Enter C code:\n");

    if (yyparse() == 0) {
        printf("Syntax is correct!\n");

        if (semantic_error_count > 0) {
            printf("Total Semantic Errors: %d\n", semantic_error_count);
        }
        else {
            printf("Semantic Analysis: Passed!\n");

            optimize_tac();

            printf("Optimization completed!\n");

            print_tac();

            build_cfg_from_tac();
            print_cfg();

            generate_c_code("generated_c.c");
        }
    }

    return 0;
}