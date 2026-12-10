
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

static bool validAssignmentType(const std::string& target,
                                const std::string& source) {
    return target == source || (target == "float" && source == "int");
}
%}

%union {
    std::string* text;
    Expression* expr;
}

%token INT FLOAT PRINT IF ELSE WHILE CLASS
%token <text> ID NUMBER FLOAT_NUMBER
%token INVALID

%type <expr> expression condition

%destructor { delete $$; } <text>
%destructor { delete $$; } <expr>

%left '<' '>' 
%left '+' '-'
%left '*' '/'
%right UMINUS

%nonassoc IFX
%nonassoc ELSE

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
    | class_declaration
    | '{' statements '}'
    ;

declaration:
    INT ID
    {
        compiler.declareVariable(*$2, "int");
        delete $2;
    }
    | FLOAT ID
    {
        compiler.declareVariable(*$2, "float");
        delete $2;
    }
    | INT ID '=' expression
    {
        std::string name = *$2;
        if (compiler.declareVariable(name, "int")) {
            if (validAssignmentType("int", $4->type))
                compiler.addInstruction(name, $4->place, "=", "");
            else
                compiler.semanticErrors++;
        }
        delete $2;
        delete $4;
    }
    | FLOAT ID '=' expression
    {
        std::string name = *$2;
        if (compiler.declareVariable(name, "float")) {
            if (validAssignmentType("float", $4->type))
                compiler.addInstruction(name, $4->place, "=", "");
            else
                compiler.semanticErrors++;
        }
        delete $2;
        delete $4;
    }
    | INT ID '[' NUMBER ']'
    {
        compiler.declareArray(*$2, "int", std::stoi(*$4));
        delete $2;
        delete $4;
    }
    | FLOAT ID '[' NUMBER ']'
    {
        compiler.declareArray(*$2, "float", std::stoi(*$4));
        delete $2;
        delete $4;
    }
    ;

assignment:
    ID '=' expression
    {
        std::string name = *$1;
        if (compiler.checkVariable(name)) {
            std::string type = compiler.getVariableType(name);
            if (validAssignmentType(type, $3->type))
                compiler.addInstruction(name, $3->place, "=", "");
            else
                compiler.semanticErrors++;
        } else {
            compiler.semanticErrors++;
            std::cerr << "Undeclared variable: " << name << "\n";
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

condition:
    expression '<' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = "int";
        compiler.addInstruction($$->place, $1->place, "<", $3->place);
        delete $1;
        delete $3;
    }
    | expression '>' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = "int";
        compiler.addInstruction($$->place, $1->place, ">", $3->place);
        delete $1;
        delete $3;
    }
    | expression
    {
        $$ = $1;
    }
    ;

if_statement:
    IF '(' condition ')'
    {
        $<text>$ = new std::string(compiler.newLabel());
        compiler.addInstruction(*$<text>$, $3->place, "ifFalse", "");
        delete $3;
    }
    statement %prec IFX
    {
        compiler.addInstruction(*$<text>5, "", "label", "");
        delete $<text>5;
    }
    | IF '(' condition ')'
    {
        $<text>$ = new std::string(compiler.newLabel());
        compiler.addInstruction(*$<text>$, $3->place, "ifFalse", "");
        delete $3;
    }
    statement ELSE
    {
        $<text>$ = new std::string(compiler.newLabel());
        compiler.addInstruction(*$<text>$, "", "goto", "");
        compiler.addInstruction(*$<text>5, "", "label", "");
    }
    statement
    {
        compiler.addInstruction(*$<text>5, "", "label", "");
        delete $<text>5;
        delete $<text>8;
    }
    ;

while_statement:
    WHILE '(' condition ')'
    {
        $<text>$ = new std::string(compiler.newLabel());
        $<text>0 = new std::string(compiler.newLabel());
        compiler.addInstruction(*$<text>$, "", "label", "");
        compiler.addInstruction(*$<text>0, $3->place, "ifFalse", "");
        delete $3;
    }
    statement
    {
        compiler.addInstruction(*$<text>5, "", "goto", "");
        compiler.addInstruction(*$<text>0, "", "label", "");
        delete $<text>5;
        delete $<text>0;
    }
    ;

class_declaration:
    CLASS ID '{' class_members '}' ';'
    {
        delete $2;
    }
    ;

class_members:
    %empty
    | class_members INT ID ';'
    {
        delete $3;
    }
    | class_members FLOAT ID ';'
    {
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
    | FLOAT_NUMBER
    {
        $$ = new Expression;
        $$->place = *$1;
        $$->type = "float";
        delete $1;
    }
    | ID
    {
        std::string name = *$1;
        $$ = new Expression;
        $$->place = name;
        $$->type = compiler.checkVariable(name)
            ? compiler.getVariableType(name) : "int";
        delete $1;
    }
    | expression '+' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = ($1->type == "float" || $3->type == "float") ? "float" : "int";
        compiler.addInstruction($$->place, $1->place, "+", $3->place);
        delete $1;
        delete $3;
    }
    | expression '-' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = ($1->type == "float" || $3->type == "float") ? "float" : "int";
        compiler.addInstruction($$->place, $1->place, "-", $3->place);
        delete $1;
        delete $3;
    }
    | expression '*' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = ($1->type == "float" || $3->type == "float") ? "float" : "int";
        compiler.addInstruction($$->place, $1->place, "*", $3->place);
        delete $1;
        delete $3;
    }
    | expression '/' expression
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = "float";
        compiler.addInstruction($$->place, $1->place, "/", $3->place);
        delete $1;
        delete $3;
    }
    | '-' expression %prec UMINUS
    {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = $2->type;
        compiler.addInstruction($$->place, "0", "-", $2->place);
        delete $2;
    }
    | '(' expression ')'
    {
        $$ = $2;
    }
    ;

%%

void yyerror(const char* message) {
    std::cerr << "Syntax Error: " << message << "\n";
    compiler.syntaxErrors++;
}

