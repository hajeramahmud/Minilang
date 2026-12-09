
%code requires {
    #include "cpp_compiler.hpp"
    #include <string>
}

%{
#include <iostream>
#include <string>
#include "cpp_compiler.hpp"

int yylex(void);
void yyerror(const char* message);

static bool validAssignmentType(
    const std::string& target,
    const std::string& source
) {
    if (target == "float" && source == "int") {
        return true;
    }

    return target == source;
}
%}

%union {
    std::string* text;
    Expression* expr;
}

%token INT FLOAT PRINT
%token <text> ID NUMBER FLOAT_NUMBER
%token INVALID

%type <expr> expression

%destructor { delete $$; } <text>
%destructor { delete $$; } <expr>

%left '+' '-'
%left '*' '/'
%right UMINUS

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
    ;

declaration:
    INT ID
    {
        compiler.declareVariable(*$2, "int");
        delete $2;
    }
    |
    INT ID '=' expression
    {
        std::string name = *$2;

        if (compiler.declareVariable(name, "int")) {
            if (validAssignmentType("int", $4->type)) {
                compiler.addInstruction(name, $4->place, "", "");
            }
            else {
                std::cerr
                    << "Semantic Error: Cannot assign float value to int variable '"
                    << name << "'.\n";
                compiler.semanticErrors++;
            }
        }

        delete $2;
        delete $4;
    }
    |
    FLOAT ID
    {
        compiler.declareVariable(*$2, "float");
        delete $2;
    }
    |
    FLOAT ID '=' expression
    {
        std::string name = *$2;

        if (compiler.declareVariable(name, "float")) {
            if (validAssignmentType("float", $4->type)) {
                compiler.addInstruction(name, $4->place, "", "");
            }
            else {
                std::cerr
                    << "Semantic Error: Invalid assignment to float variable '"
                    << name << "'.\n";
                compiler.semanticErrors++;
            }
        }

        delete $2;
        delete $4;
    }
    ;

assignment:
    ID '=' expression
    {
        std::string name = *$1;

        if (compiler.checkVariable(name)) {
            std::string targetType =
                compiler.getVariableType(name);

            if (validAssignmentType(targetType, $3->type)) {
                compiler.addInstruction(name, $3->place, "", "");
            }
            else {
                std::cerr
                    << "Semantic Error: Type mismatch in assignment to '"
                    << name << "'.\n";
                compiler.semanticErrors++;
            }
        }

        delete $1;
        delete $3;
    }
    ;

print_statement:
    PRINT '(' expression ')'
    {
        compiler.addInstruction("print", $3->place, "print", "");
        delete $3;
    }
    ;

expression:
    NUMBER
    {
        $$ = new Expression;
        $$->place = *$1;
        $$->type = "int";
        delete $1;
    }
    |
    FLOAT_NUMBER
    {
        $$ = new Expression;
        $$->place = *$1;
        $$->type = "float";
        delete $1;
    }
    |
    ID
    {
        std::string name = *$1;

        $$ = new Expression;
        $$->place = name;

        if (compiler.checkVariable(name)) {
            $$->type = compiler.getVariableType(name);
        }
        else {
            $$->type = "int";
        }

        delete $1;
    }
    |
    expression '+' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type =
            ($1->type == "float" || $3->type == "float")
            ? "float" : "int";

        compiler.addInstruction(
            $$->place, $1->place, "+", $3->place
        );

        delete $1;
        delete $3;
    }
    |
    expression '-' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type =
            ($1->type == "float" || $3->type == "float")
            ? "float" : "int";

        compiler.addInstruction(
            $$->place, $1->place, "-", $3->place
        );

        delete $1;
        delete $3;
    }
    |
    expression '*' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type =
            ($1->type == "float" || $3->type == "float")
            ? "float" : "int";

        compiler.addInstruction(
            $$->place, $1->place, "*", $3->place
        );

        delete $1;
        delete $3;
    }
    |
    expression '/' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = "float";

        compiler.addInstruction(
            $$->place, $1->place, "/", $3->place
        );

        delete $1;
        delete $3;
    }
    |
    '-' expression %prec UMINUS
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = $2->type;

        compiler.addInstruction(
            $$->place, "0", "-", $2->place
        );

        delete $2;
    }
    |
    '(' expression ')'
    {
        $$ = $2;
    }
    ;

%%

void yyerror(const char* message)
{
    std::cerr << "Syntax Error: " << message << "\n";
    compiler.syntaxErrors++;
}
