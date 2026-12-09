
%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "symbol_table.h"
#include "java_parser.tab.h"
#include "java_codegen_bridge.h"

int yylex(void);
void yyerror(const char *message);

extern int yylineno;

SymbolTable symbolTable;
int semanticErrors = 0;

// =====================================
// Semantic Analysis Helper Functions
// =====================================

int isNumeric(DataType type)
{
    return type == TYPE_INT || type == TYPE_FLOAT;
}

int declareVariable(const char *name, DataType type)
{
    if (!declareSymbol(&symbolTable, name, type))
    {
        fprintf(stderr,
            "Semantic Error at line %d: Variable '%s' already declared.\n",
            yylineno, name);

        semanticErrors++;
        return 0;
    }

    return 1;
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

void checkTypeCompatibility(
    DataType target,
    DataType value,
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

DataType arithmeticResult(
    DataType left,
    DataType right,
    int isModulo)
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

// =====================================
// Expression Helper Functions
// =====================================

ExprValue *makeExpr(DataType type, const char *place)
{
    ExprValue *result =
        (ExprValue *)malloc(sizeof(ExprValue));

    if (result == NULL)
    {
        fprintf(stderr, "Memory allocation failed.\n");
        exit(EXIT_FAILURE);
    }

    result->type = type;
    result->place = strdup(place);

    if (result->place == NULL)
    {
        free(result);
        fprintf(stderr, "Memory allocation failed.\n");
        exit(EXIT_FAILURE);
    }

    return result;
}

void freeExpr(ExprValue *expr)
{
    if (expr != NULL)
    {
        free(expr->place);
        free(expr);
    }
}

ExprValue *makeArithmeticExpr(
    ExprValue *left,
    ExprValue *right,
    const char *operation,
    int isModulo)
{
    DataType resultType = arithmeticResult(
        left->type,
        right->type,
        isModulo
    );

    ExprValue *result;

    if (resultType == TYPE_ERROR)
    {
        result = makeExpr(TYPE_ERROR, "0");
    }
    else
    {
        char *temp = tacArithmeticTyped(
            left->place,
            operation,
            right->place,
            (int)resultType
        );

        if (temp == NULL)
        {
            fprintf(stderr, "TAC memory allocation failed.\n");
            exit(EXIT_FAILURE);
        }

        result = makeExpr(resultType, temp);
        free(temp);
    }

    freeExpr(left);
    freeExpr(right);

    return result;
}

ExprValue *makeComparisonExpr(
    ExprValue *left,
    ExprValue *right,
    const char *operation)
{
    DataType resultType = comparisonResult(
        left->type,
        right->type
    );

    ExprValue *result;

    if (resultType == TYPE_ERROR)
    {
        result = makeExpr(TYPE_ERROR, "0");
    }
    else
    {
        char *temp = tacComparison(
            left->place,
            operation,
            right->place
        );

        if (temp == NULL)
        {
            fprintf(stderr, "TAC memory allocation failed.\n");
            exit(EXIT_FAILURE);
        }

        result = makeExpr(TYPE_BOOLEAN, temp);
        free(temp);
    }

    freeExpr(left);
    freeExpr(right);

    return result;
}

// =====================================
// IF Context Helper Functions
// =====================================

IfContext *createIfContext(void)
{
    IfContext *context =
        (IfContext *)malloc(sizeof(IfContext));

    if (context == NULL)
    {
        fprintf(stderr, "Memory allocation failed.\n");
        exit(EXIT_FAILURE);
    }

    context->elseLabel = tacNewLabel();
    context->endLabel = tacNewLabel();

    if (context->elseLabel == NULL ||
        context->endLabel == NULL)
    {
        fprintf(stderr, "Label allocation failed.\n");
        exit(EXIT_FAILURE);
    }

    return context;
}

void freeIfContext(IfContext *context)
{
    if (context != NULL)
    {
        free(context->elseLabel);
        free(context->endLabel);
        free(context);
    }
}

// =====================================
// WHILE Context Helper Functions
// =====================================

WhileContext *createWhileContext(void)
{
    WhileContext *context =
        (WhileContext *)malloc(sizeof(WhileContext));

    if (context == NULL)
    {
        fprintf(stderr, "Memory allocation failed.\n");
        exit(EXIT_FAILURE);
    }

    context->startLabel = tacNewLabel();
    context->exitLabel = tacNewLabel();

    if (context->startLabel == NULL ||
        context->exitLabel == NULL)
    {
        fprintf(stderr, "Label allocation failed.\n");
        exit(EXIT_FAILURE);
    }

    tacGenerateLabel(context->startLabel);

    return context;
}

void freeWhileContext(WhileContext *context)
{
    if (context != NULL)
    {
        free(context->startLabel);
        free(context->exitLabel);
        free(context);
    }
}

%}

%code requires {
    #include "symbol_table.h"

    typedef struct {
        DataType type;
        char *place;
    } ExprValue;

    typedef struct {
        char *elseLabel;
        char *endLabel;
    } IfContext;

    typedef struct {
        char *startLabel;
        char *exitLabel;
    } WhileContext;
}

%define parse.error verbose

%union {
    char *text;
    int type;
    ExprValue *expr;
    IfContext *ifContext;
    WhileContext *whileContext;
}

%token CLASS PUBLIC STATIC VOID
%token INT FLOAT_TYPE CHAR BOOLEAN STRING

%token IF ELSE WHILE TRUE FALSE
%token PRINTLN

%token <text> IDENTIFIER NUMBER FLOAT_NUMBER CHAR_LITERAL

%token PLUS MINUS MULTIPLY DIVIDE MODULO ASSIGN

%token EQUAL NOT_EQUAL
%token LESS_THAN GREATER_THAN
%token LESS_EQUAL GREATER_EQUAL

%token LPAREN RPAREN
%token LBRACE RBRACE
%token LBRACKET RBRACKET
%token SEMICOLON COMMA

%token INVALID

%type <type> data_type
%type <expr> expression condition

%type <ifContext> if_start
%type <whileContext> while_start

%left EQUAL NOT_EQUAL LESS_THAN GREATER_THAN LESS_EQUAL GREATER_EQUAL
%left PLUS MINUS
%left MULTIPLY DIVIDE MODULO

%start program

%%

// =====================================
// Program Grammar
// =====================================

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

// =====================================
// Variable Declaration
// =====================================

declaration:
    data_type IDENTIFIER SEMICOLON
    {
        if (declareVariable($2, (DataType)$1))
        {
            tacDeclareVariable($2, (int)$1);
        }

        free($2);
    }
    |
    data_type IDENTIFIER ASSIGN expression SEMICOLON
    {
        checkTypeCompatibility(
            (DataType)$1,
            $4->type,
            $2
        );

        if (declareVariable($2, (DataType)$1))
        {
            tacDeclareVariable($2, (int)$1);

            if ($4->type != TYPE_ERROR &&
                ((DataType)$1 == $4->type ||
                 ((DataType)$1 == TYPE_FLOAT &&
                  $4->type == TYPE_INT)))
            {
                tacAssignment($2, $4->place);
            }
        }

        free($2);
        freeExpr($4);
    }
    ;

data_type:
      INT         { $$ = TYPE_INT; }
    | FLOAT_TYPE  { $$ = TYPE_FLOAT; }
    | CHAR        { $$ = TYPE_CHAR; }
    | BOOLEAN     { $$ = TYPE_BOOLEAN; }
    ;

// =====================================
// Assignment
// =====================================

assignment:
    IDENTIFIER ASSIGN expression SEMICOLON
    {
        DataType targetType = getVariableType($1);

        checkTypeCompatibility(
            targetType,
            $3->type,
            $1
        );

        if (targetType != TYPE_ERROR &&
            $3->type != TYPE_ERROR &&
            (targetType == $3->type ||
             (targetType == TYPE_FLOAT &&
              $3->type == TYPE_INT)))
        {
            tacAssignment($1, $3->place);
        }

        free($1);
        freeExpr($3);
    }
    ;

// =====================================
// Print Statement
// =====================================

print_statement:
    PRINTLN LPAREN expression RPAREN SEMICOLON
    {
        if ($3->type != TYPE_ERROR)
            tacPrintValue($3->place);

        freeExpr($3);
    }
    ;

// =====================================
// IF / ELSE
// =====================================

if_start:
    IF LPAREN condition RPAREN
    {
        $$ = createIfContext();

        if ($3->type != TYPE_BOOLEAN &&
            $3->type != TYPE_ERROR)
        {
            fprintf(stderr,
                "Semantic Error at line %d: IF condition must be boolean.\n",
                yylineno);

            semanticErrors++;
        }

        if ($3->type == TYPE_BOOLEAN)
        {
            tacGenerateIfFalseGoto(
                $3->place,
                $$->elseLabel
            );
        }

        freeExpr($3);
    }
    ;

if_statement:
    if_start LBRACE statements RBRACE
    {
        tacGenerateLabel($1->elseLabel);
        tacGenerateLabel($1->endLabel);

        freeIfContext($1);
    }
    |
    if_start LBRACE statements RBRACE
    ELSE
    {
        tacGenerateGoto($1->endLabel);
        tacGenerateLabel($1->elseLabel);
    }
    LBRACE statements RBRACE
    {
        tacGenerateLabel($1->endLabel);

        freeIfContext($1);
    }
    ;

// =====================================
// WHILE Loop
// =====================================

while_start:
    WHILE
    {
        $$ = createWhileContext();
    }
    ;

while_statement:
    while_start LPAREN condition RPAREN
    {
        if ($3->type != TYPE_BOOLEAN &&
            $3->type != TYPE_ERROR)
        {
            fprintf(stderr,
                "Semantic Error at line %d: WHILE condition must be boolean.\n",
                yylineno);

            semanticErrors++;
        }

        if ($3->type == TYPE_BOOLEAN)
        {
            tacGenerateIfFalseGoto(
                $3->place,
                $1->exitLabel
            );
        }

        freeExpr($3);
    }
    LBRACE statements RBRACE
    {
        tacGenerateGoto($1->startLabel);
        tacGenerateLabel($1->exitLabel);

        freeWhileContext($1);
    }
    ;

// =====================================
// Conditions
// =====================================

condition:
    expression
    {
        $$ = $1;
    }
    ;

// =====================================
// Expressions
// =====================================

expression:
      NUMBER
      {
          $$ = makeExpr(TYPE_INT, $1);
          free($1);
      }
    |
      FLOAT_NUMBER
      {
          $$ = makeExpr(TYPE_FLOAT, $1);
          free($1);
      }
    |
      CHAR_LITERAL
      {
          $$ = makeExpr(TYPE_CHAR, $1);
          free($1);
      }
    |
      IDENTIFIER
      {
          DataType type = getVariableType($1);

          $$ = makeExpr(type, $1);

          free($1);
      }
    |
      TRUE
      {
          $$ = makeExpr(TYPE_BOOLEAN, "true");
      }
    |
      FALSE
      {
          $$ = makeExpr(TYPE_BOOLEAN, "false");
      }
    |
      LPAREN expression RPAREN
      {
          $$ = $2;
      }
    |
      expression PLUS expression
      {
          $$ = makeArithmeticExpr($1, $3, "+", 0);
      }
    |
      expression MINUS expression
      {
          $$ = makeArithmeticExpr($1, $3, "-", 0);
      }
    |
      expression MULTIPLY expression
      {
          $$ = makeArithmeticExpr($1, $3, "*", 0);
      }
    |
      expression DIVIDE expression
      {
          $$ = makeArithmeticExpr($1, $3, "/", 0);
      }
    |
      expression MODULO expression
      {
          $$ = makeArithmeticExpr($1, $3, "%", 1);
      }
    |
      expression EQUAL expression
      {
          $$ = makeComparisonExpr($1, $3, "==");
      }
    |
      expression NOT_EQUAL expression
      {
          $$ = makeComparisonExpr($1, $3, "!=");
      }
    |
      expression LESS_THAN expression
      {
          $$ = makeComparisonExpr($1, $3, "<");
      }
    |
      expression GREATER_THAN expression
      {
          $$ = makeComparisonExpr($1, $3, ">");
      }
    |
      expression LESS_EQUAL expression
      {
          $$ = makeComparisonExpr($1, $3, "<=");
      }
    |
      expression GREATER_EQUAL expression
      {
          $$ = makeComparisonExpr($1, $3, ">=");
      }
    ;

%%

// =====================================
// Error Handling
// =====================================

void yyerror(const char *message)
{
    fprintf(stderr,
        "Syntax Error at line %d: %s\n",
        yylineno,
        message);
}

// =====================================
// Main Function
// =====================================

int main(void)
{
    // Remove output from any previous successful compilation.
    // This prevents an old generated Java file from being
    // mistaken for the output of the current source program.
    remove("output/GeneratedProgram.java");

    initSymbolTable(&symbolTable);

    tacReset();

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

        tacDisplay();
        tacOptimizeDisplay();

        return 0;
    }

    printf("\nProgram contains syntax errors.\n");

    return 1;
}