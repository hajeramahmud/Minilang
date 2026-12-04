
%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int yylex(void);
void yyerror(const char *message);

extern int yylineno;

char declaredVariables[100][100];
int variableCount = 0;
int semanticErrors = 0;

int declareVariable(const char *name)
{
    for (int i = 0; i < variableCount; i++)
    {
        if (strcmp(declaredVariables[i], name) == 0)
        {
            fprintf(stderr,
                "Semantic Error at line %d: "
                "Variable '%s' already declared.\n",
                yylineno, name);

            semanticErrors++;
            return 0;
        }
    }

    if (variableCount >= 100)
    {
        fprintf(stderr,
            "Semantic Error: Symbol table is full.\n");

        semanticErrors++;
        return 0;
    }

    strcpy(declaredVariables[variableCount], name);
    variableCount++;

    return 1;
}

%}

%define parse.error verbose

%union {
    char *text;
}

%token CLASS PUBLIC STATIC VOID
%token INT FLOAT_TYPE CHAR BOOLEAN STRING
%token IF ELSE WHILE TRUE FALSE
%token PRINTLN

%token <text> IDENTIFIER
%token NUMBER FLOAT_NUMBER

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
        printf("\nJava program parsing completed.\n");
        free($2);
        free($7);
        free($12);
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
      {
          declareVariable($2);
          free($2);
      }
    | data_type IDENTIFIER ASSIGN expression SEMICOLON
      {
          declareVariable($2);
          free($2);
      }
    ;

data_type:
      INT
    | FLOAT_TYPE
    | CHAR
    | BOOLEAN
    ;

assignment:
    IDENTIFIER ASSIGN expression SEMICOLON
    {
        free($1);
    }
    ;

print_statement:
    PRINTLN LPAREN expression RPAREN SEMICOLON
    ;

if_statement:
      IF LPAREN condition RPAREN
      LBRACE statements RBRACE
    | IF LPAREN condition RPAREN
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
      {
          free($1);
      }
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
    fprintf(stderr,
        "Syntax Error at line %d: %s\n",
        yylineno, message);
}

int main(void)
{
    printf("\n===== JAVA SYNTAX AND SEMANTIC ANALYSIS =====\n");

    if (yyparse() == 0)
    {
        if (semanticErrors > 0)
        {
            printf("\nSemantic Analysis Failed: %d error(s).\n",
                   semanticErrors);
            return 1;
        }

        printf("\nSyntax Analysis Successful!\n");
        printf("Semantic Analysis Successful!\n");

        return 0;
    }

    printf("\nProgram contains syntax errors.\n");

    return 1;
}
