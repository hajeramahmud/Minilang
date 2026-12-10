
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

#define MAX_ARRAYS 100
#define MAX_ARRAY_NAME 100

char arrayNames[MAX_ARRAYS][MAX_ARRAY_NAME];
DataType arrayTypes[MAX_ARRAYS];
int arrayCount = 0;

int findArray(const char *name)
{
    for (int i = 0; i < arrayCount; i++)
        if (strcmp(arrayNames[i], name) == 0)
            return i;
    return -1;
}

int isArray(const char *name)
{
    return findArray(name) >= 0;
}

int declareArray(const char *name, DataType type)
{
    if (getSymbolType(&symbolTable, name) != TYPE_ERROR ||
        isArray(name))
    {
        fprintf(stderr,
            "Semantic Error at line %d: Variable '%s' already declared.\n",
            yylineno, name);
        semanticErrors++;
        return 0;
    }

    if (type != TYPE_INT && type != TYPE_FLOAT)
    {
        fprintf(stderr,
            "Semantic Error at line %d: Only int[] and float[] arrays are supported.\n",
            yylineno);
        semanticErrors++;
        return 0;
    }

    if (arrayCount >= MAX_ARRAYS)
    {
        fprintf(stderr, "Semantic Error: Maximum array limit reached.\n");
        semanticErrors++;
        return 0;
    }

    strncpy(arrayNames[arrayCount], name, MAX_ARRAY_NAME - 1);
    arrayNames[arrayCount][MAX_ARRAY_NAME - 1] = '\0';
    arrayTypes[arrayCount] = type;
    arrayCount++;
    return 1;
}

DataType getArrayType(const char *name)
{
    int index = findArray(name);

    if (index < 0)
    {
        fprintf(stderr,
            "Semantic Error at line %d: Array '%s' is not declared.\n",
            yylineno, name);
        semanticErrors++;
        return TYPE_ERROR;
    }

    return arrayTypes[index];
}

int isNumeric(DataType type)
{
    return type == TYPE_INT || type == TYPE_FLOAT;
}

int declareVariable(const char *name, DataType type)
{
    if (isArray(name) ||
        !declareSymbol(&symbolTable, name, type))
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
    if (isArray(name))
    {
        fprintf(stderr,
            "Semantic Error at line %d: Array '%s' cannot be used as a scalar variable.\n",
            yylineno, name);
        semanticErrors++;
        return TYPE_ERROR;
    }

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
            "Semantic Error at line %d: Type mismatch for '%s'.\n",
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

    return (left == TYPE_FLOAT || right == TYPE_FLOAT)
        ? TYPE_FLOAT : TYPE_INT;
}

DataType comparisonResult(DataType left, DataType right)
{
    if (left == TYPE_ERROR || right == TYPE_ERROR)
        return TYPE_ERROR;

    if ((isNumeric(left) && isNumeric(right)) || left == right)
        return TYPE_BOOLEAN;

    fprintf(stderr,
        "Semantic Error at line %d: Incompatible types in comparison.\n",
        yylineno);
    semanticErrors++;
    return TYPE_ERROR;
}

ExprValue *makeExpr(DataType type, const char *place)
{
    ExprValue *result = (ExprValue *)malloc(sizeof(ExprValue));
    if (!result) exit(EXIT_FAILURE);

    result->type = type;
    result->place = strdup(place);

    if (!result->place)
    {
        free(result);
        exit(EXIT_FAILURE);
    }

    return result;
}

void freeExpr(ExprValue *expr)
{
    if (expr)
    {
        free(expr->place);
        free(expr);
    }
}

ArrayInit *makeArrayInit(ExprValue *expr)
{
    ArrayInit *result = (ArrayInit *)malloc(sizeof(ArrayInit));
    if (!result) exit(EXIT_FAILURE);

    result->text = strdup(expr->place);
    result->type = expr->type;
    result->valid = isNumeric(expr->type);

    if (!result->valid)
    {
        fprintf(stderr,
            "Semantic Error at line %d: Array initializer values must be numeric.\n",
            yylineno);
        semanticErrors++;
    }

    freeExpr(expr);
    return result;
}

ArrayInit *appendArrayInit(ArrayInit *list, ExprValue *expr)
{
    if (!list || !expr)
        return list;

    size_t oldLength = strlen(list->text);
    size_t newLength = strlen(expr->place);

    char *combined = (char *)malloc(oldLength + newLength + 2);
    if (!combined) exit(EXIT_FAILURE);

    strcpy(combined, list->text);
    strcat(combined, ",");
    strcat(combined, expr->place);

    free(list->text);
    list->text = combined;

    if (!isNumeric(expr->type))
    {
        fprintf(stderr,
            "Semantic Error at line %d: Array initializer values must be numeric.\n",
            yylineno);
        semanticErrors++;
        list->valid = 0;
    }
    else if (expr->type == TYPE_FLOAT)
    {
        list->type = TYPE_FLOAT;
    }

    freeExpr(expr);
    return list;
}

void freeArrayInit(ArrayInit *list)
{
    if (list)
    {
        free(list->text);
        free(list);
    }
}

ExprValue *makeArithmeticExpr(
    ExprValue *left,
    ExprValue *right,
    const char *operation,
    int isModulo)
{
    DataType resultType =
        arithmeticResult(left->type, right->type, isModulo);

    ExprValue *result;

    if (resultType == TYPE_ERROR)
        result = makeExpr(TYPE_ERROR, "0");
    else
    {
        char *temp = tacArithmeticTyped(
            left->place, operation, right->place, (int)resultType);

        result = makeExpr(resultType, temp ? temp : "0");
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
    DataType resultType =
        comparisonResult(left->type, right->type);

    ExprValue *result;

    if (resultType == TYPE_ERROR)
        result = makeExpr(TYPE_ERROR, "false");
    else
    {
        char *temp = tacComparison(
            left->place, operation, right->place);

        result = makeExpr(TYPE_BOOLEAN, temp ? temp : "false");
        free(temp);
    }

    freeExpr(left);
    freeExpr(right);
    return result;
}

IfContext *createIfContext(void)
{
    IfContext *context = (IfContext *)malloc(sizeof(IfContext));
    if (!context) exit(EXIT_FAILURE);

    context->elseLabel = tacNewLabel();
    context->endLabel = tacNewLabel();

    if (!context->elseLabel || !context->endLabel)
        exit(EXIT_FAILURE);

    return context;
}

void freeIfContext(IfContext *context)
{
    if (context)
    {
        free(context->elseLabel);
        free(context->endLabel);
        free(context);
    }
}

WhileContext *createWhileContext(void)
{
    WhileContext *context = (WhileContext *)malloc(sizeof(WhileContext));
    if (!context) exit(EXIT_FAILURE);

    context->startLabel = tacNewLabel();
    context->exitLabel = tacNewLabel();

    if (!context->startLabel || !context->exitLabel)
        exit(EXIT_FAILURE);

    tacGenerateLabel(context->startLabel);
    return context;
}

void freeWhileContext(WhileContext *context)
{
    if (context)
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

    typedef struct {
        char *text;
        DataType type;
        int valid;
    } ArrayInit;
}

%define parse.error verbose

%union {
    char *text;
    int type;
    ExprValue *expr;
    IfContext *ifContext;
    WhileContext *whileContext;
    ArrayInit *arrayInit;
}

%token CLASS PUBLIC STATIC VOID
%token INT FLOAT_TYPE CHAR BOOLEAN STRING
%token IF ELSE WHILE TRUE FALSE
%token PRINTLN

%token <text> IDENTIFIER NUMBER FLOAT_NUMBER CHAR_LITERAL

%token PLUS MINUS MULTIPLY DIVIDE MODULO ASSIGN
%token EQUAL NOT_EQUAL LESS_THAN GREATER_THAN
%token LESS_EQUAL GREATER_EQUAL

%token LPAREN RPAREN LBRACE RBRACE
%token LBRACKET RBRACKET DOT
%token SEMICOLON COMMA
%token INVALID

%type <type> data_type
%type <expr> expression condition
%type <ifContext> if_start
%type <whileContext> while_start
%type <arrayInit> array_values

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
    | array_assignment
    | print_statement
    | if_statement
    | while_statement
    ;

declaration:
    data_type IDENTIFIER SEMICOLON
    {
        if (declareVariable($2, (DataType)$1))
            tacDeclareVariable($2, (int)$1);
        free($2);
    }
    |
    data_type IDENTIFIER ASSIGN expression SEMICOLON
    {
        checkTypeCompatibility((DataType)$1, $4->type, $2);

        if (declareVariable($2, (DataType)$1))
        {
            tacDeclareVariable($2, (int)$1);

            if ($4->type != TYPE_ERROR &&
                ((DataType)$1 == $4->type ||
                 ((DataType)$1 == TYPE_FLOAT &&
                  $4->type == TYPE_INT)))
                tacAssignment($2, $4->place);
        }

        free($2);
        freeExpr($4);
    }
    |
    data_type LBRACKET RBRACKET IDENTIFIER SEMICOLON
    {
        if (declareArray($4, (DataType)$1))
            tacArrayDeclare($4, (int)$1);
        free($4);
    }
    |
    data_type LBRACKET RBRACKET IDENTIFIER ASSIGN
    LBRACE array_values RBRACE SEMICOLON
    {
        int declared = declareArray($4, (DataType)$1);

        if ($7->valid)
        {
            if ((DataType)$1 == TYPE_INT &&
                $7->type == TYPE_FLOAT)
            {
                fprintf(stderr,
                    "Semantic Error at line %d: Float value cannot initialize int[] array '%s'.\n",
                    yylineno, $4);
                semanticErrors++;
            }
            else if (declared)
            {
                tacArrayDeclare($4, (int)$1);
                tacArrayInitialize($4, $7->text);
            }
        }
        else if (declared)
        {
            tacArrayDeclare($4, (int)$1);
        }

        free($4);
        freeArrayInit($7);
    }
    ;

array_values:
    expression
    {
        $$ = makeArrayInit($1);
    }
    |
    array_values COMMA expression
    {
        $$ = appendArrayInit($1, $3);
    }
    ;

data_type:
      INT        { $$ = TYPE_INT; }
    | FLOAT_TYPE { $$ = TYPE_FLOAT; }
    | CHAR       { $$ = TYPE_CHAR; }
    | BOOLEAN    { $$ = TYPE_BOOLEAN; }
    ;

assignment:
    IDENTIFIER ASSIGN expression SEMICOLON
    {
        DataType targetType = getVariableType($1);

        checkTypeCompatibility(targetType, $3->type, $1);

        if (targetType != TYPE_ERROR &&
            $3->type != TYPE_ERROR &&
            (targetType == $3->type ||
             (targetType == TYPE_FLOAT && $3->type == TYPE_INT)))
            tacAssignment($1, $3->place);

        free($1);
        freeExpr($3);
    }
    ;

array_assignment:
    IDENTIFIER LBRACKET expression RBRACKET
    ASSIGN expression SEMICOLON
    {
        DataType targetType = getArrayType($1);

        if ($3->type != TYPE_INT && $3->type != TYPE_ERROR)
        {
            fprintf(stderr,
                "Semantic Error at line %d: Array index must be an integer.\n",
                yylineno);
            semanticErrors++;
        }

        checkTypeCompatibility(targetType, $6->type, $1);

        if (targetType != TYPE_ERROR &&
            $3->type == TYPE_INT &&
            $6->type != TYPE_ERROR &&
            (targetType == $6->type ||
             (targetType == TYPE_FLOAT && $6->type == TYPE_INT)))
            tacArraySet($1, $3->place, $6->place);

        free($1);
        freeExpr($3);
        freeExpr($6);
    }
    ;

print_statement:
    PRINTLN LPAREN expression RPAREN SEMICOLON
    {
        if ($3->type != TYPE_ERROR)
            tacPrintValue($3->place);
        freeExpr($3);
    }
    ;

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
            tacGenerateIfFalseGoto($3->place, $$->elseLabel);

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
    if_start LBRACE statements RBRACE ELSE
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
            tacGenerateIfFalseGoto($3->place, $1->exitLabel);

        freeExpr($3);
    }
    LBRACE statements RBRACE
    {
        tacGenerateGoto($1->startLabel);
        tacGenerateLabel($1->exitLabel);
        freeWhileContext($1);
    }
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
      IDENTIFIER LBRACKET expression RBRACKET
      {
          DataType type = getArrayType($1);

          if ($3->type != TYPE_INT && $3->type != TYPE_ERROR)
          {
              fprintf(stderr,
                  "Semantic Error at line %d: Array index must be an integer.\n",
                  yylineno);
              semanticErrors++;
              type = TYPE_ERROR;
          }

          if (type == TYPE_ERROR)
              $$ = makeExpr(TYPE_ERROR, "0");
          else
          {
              char *temp = tacArrayGet($1, $3->place, (int)type);
              $$ = makeExpr(type, temp ? temp : "0");
              free(temp);
          }

          free($1);
          freeExpr($3);
      }
    |
      IDENTIFIER DOT IDENTIFIER
      {
          if (strcmp($3, "length") != 0)
          {
              fprintf(stderr,
                  "Semantic Error at line %d: Only array .length is supported.\n",
                  yylineno);
              semanticErrors++;
              $$ = makeExpr(TYPE_ERROR, "0");
          }
          else
          {
              DataType type = getArrayType($1);

              if (type == TYPE_ERROR)
                  $$ = makeExpr(TYPE_ERROR, "0");
              else
              {
                  char *temp = tacArrayLength($1);
                  $$ = makeExpr(TYPE_INT, temp ? temp : "0");
                  free(temp);
              }
          }

          free($1);
          free($3);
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

void yyerror(const char *message)
{
    fprintf(stderr,
        "Syntax Error at line %d: %s\n",
        yylineno, message);
}

int main(void)
{
    remove("output/GeneratedProgram.java");

    initSymbolTable(&symbolTable);
    arrayCount = 0;
    semanticErrors = 0;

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
