
%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "symbol_table.h"

int yylex(void);
void yyerror(const char *message);

extern int yylineno;

SymbolTable symbolTable;
int semanticErrors = 0;

int isNumeric(DataType type)
{
    return type == TYPE_INT || type == TYPE_FLOAT;
}

void declareVariable(const char *name, DataType type)
{
    if (!declareSymbol(&symbolTable, name, type))
    {
        fprintf(stderr,
            "Semantic Error at line %d: Variable '%s' already declared.\n",
            yylineno, name);
        semanticErrors++;
    }
}

DataType getVariableType(const char *name)
{
    DataType type = getSymbolType(&symbolTable, name);

    if (type == TYPE_ERROR)
    {
        fprintf(stderr,
            "Semantic Error at line %d: Variable '%s' is not declared.\n",
            yylineno, name);
        semanticErrors++;
    }

    return type;
}

void checkTypeCompatibility(DataType target, DataType value,
                            const char *name)
{
    if (target == TYPE_ERROR || value == TYPE_ERROR)
        return;

    if (target == TYPE_FLOAT && value == TYPE_INT)
        return;

    if (target != value)
    {
        fprintf(stderr,
            "Semantic Error at line %d: Type mismatch for variable '%s'.\n",
            yylineno, name);
        semanticErrors++;
    }
}

/* isModulo = 1 means modulo operation; otherwise arithmetic operation */
DataType arithmeticResult(DataType left, DataType right, int isModulo)
{
    if (left == TYPE_ERROR || right == TYPE_ERROR)
        return TYPE_ERROR;

    if (!isNumeric(left) || !isNumeric(right))
    {
        fprintf(stderr,
            "Semantic Error at line %d: Arithmetic operation requires numeric types.\n",
            yylineno);
        semanticErrors++;
        return TYPE_ERROR;
    }

    if (isModulo && (left != TYPE_INT || right != TYPE_INT))
    {
        fprintf(stderr,
            "Semantic Error at line %d: Modulo requires integer operands.\n",
            yylineno);
        semanticErrors++;
        return TYPE_ERROR;
    }

    if (left == TYPE_FLOAT || right == TYPE_FLOAT)
        return TYPE_FLOAT;

    return TYPE_INT;
}

DataType comparisonResult(DataType left, DataType right)
{
    if (left == TYPE_ERROR || right == TYPE_ERROR)
        return TYPE_ERROR;

    if (isNumeric(left) && isNumeric(right))
        return TYPE_BOOLEAN;

    if (left == right)
        return TYPE_BOOLEAN;

    fprintf(stderr,
        "Semantic Error at line %d: Incompatible types in comparison.\n",
        yylineno);
    semanticErrors++;

    return TYPE_ERROR;
}
%}

%define parse.error verbose

%union {
    char *text;
    int type;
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

%type <type> data_type expression condition

%left EQUAL NOT_EQUAL LESS_THAN GREATER_THAN LESS_EQUAL GREATER_EQUAL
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
        declareVariable($2, (DataType)$1);
        free($2);
    }
    |
    data_type IDENTIFIER ASSIGN expression SEMICOLON
    {
        checkTypeCompatibility((DataType)$1, (DataType)$4, $2);
        declareVariable($2, (DataType)$1);
        free($2);
    }
    ;

data_type:
      INT         { $$ = TYPE_INT; }
    | FLOAT_TYPE  { $$ = TYPE_FLOAT; }
    | CHAR        { $$ = TYPE_CHAR; }
    | BOOLEAN     { $$ = TYPE_BOOLEAN; }
    ;

assignment:
    IDENTIFIER ASSIGN expression SEMICOLON
    {
        DataType targetType = getVariableType($1);

        checkTypeCompatibility(targetType, (DataType)$3, $1);

        free($1);
    }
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
    {
        $$ = $1;
    }
    ;

expression:
      NUMBER
      {
          $$ = TYPE_INT;
      }
    |
      FLOAT_NUMBER
      {
          $$ = TYPE_FLOAT;
      }
    |
      IDENTIFIER
      {
          $$ = getVariableType($1);
          free($1);
      }
    |
      TRUE
      {
          $$ = TYPE_BOOLEAN;
      }
    |
      FALSE
      {
          $$ = TYPE_BOOLEAN;
      }
    |
      LPAREN expression RPAREN
      {
          $$ = $2;
      }
    |
      expression PLUS expression
      {
          $$ = arithmeticResult((DataType)$1, (DataType)$3, 0);
      }
    |
      expression MINUS expression
      {
          $$ = arithmeticResult((DataType)$1, (DataType)$3, 0);
      }
    |
      expression MULTIPLY expression
      {
          $$ = arithmeticResult((DataType)$1, (DataType)$3, 0);
      }
    |
      expression DIVIDE expression
      {
          $$ = arithmeticResult((DataType)$1, (DataType)$3, 0);
      }
    |
      expression MODULO expression
      {
          $$ = arithmeticResult((DataType)$1, (DataType)$3, 1);
      }
    |
      expression EQUAL expression
      {
          $$ = comparisonResult((DataType)$1, (DataType)$3);
      }
    |
      expression NOT_EQUAL expression
      {
          $$ = comparisonResult((DataType)$1, (DataType)$3);
      }
    |
      expression LESS_THAN expression
      {
          $$ = comparisonResult((DataType)$1, (DataType)$3);
      }
    |
      expression GREATER_THAN expression
      {
          $$ = comparisonResult((DataType)$1, (DataType)$3);
      }
    |
      expression LESS_EQUAL expression
      {
          $$ = comparisonResult((DataType)$1, (DataType)$3);
      }
    |
      expression GREATER_EQUAL expression
      {
          $$ = comparisonResult((DataType)$1, (DataType)$3);
      }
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
    initSymbolTable(&symbolTable);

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
