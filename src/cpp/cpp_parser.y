
%code requires {
    #include "cpp_compiler.hpp"
    #include <string>

    struct ControlLabels {
        std::string first;
        std::string second;
    };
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
    ControlLabels* labels;
}

%token INT FLOAT PRINT IF ELSE WHILE CLASS
%token <text> ID NUMBER FLOAT_NUMBER
%token INVALID

%type <expr> expression condition
%type <labels> if_head if_else_head while_open while_head

%destructor { delete $$; } <text>
%destructor { delete $$; } <expr>
%destructor { delete $$; } <labels>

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
    INT ID {
        compiler.declareVariable(*$2, "int");
        delete $2;
    }
    | FLOAT ID {
        compiler.declareVariable(*$2, "float");
        delete $2;
    }
    | INT ID '=' expression {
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
    | FLOAT ID '=' expression {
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
    | INT ID '[' NUMBER ']' {
        compiler.declareArray(*$2, "int", std::stoi(*$4));
        delete $2;
        delete $4;
    }
    | FLOAT ID '[' NUMBER ']' {
        compiler.declareArray(*$2, "float", std::stoi(*$4));
        delete $2;
        delete $4;
    }
    ;

assignment:
    ID '=' expression {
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
    PRINT '(' expression ')' {
        compiler.addInstruction("print", $3->place, "print", "");
        delete $3;
    }
    ;

condition:
    expression '<' expression {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = "int";
        compiler.addInstruction($$->place, $1->place, "<", $3->place);
        delete $1;
        delete $3;
    }
    | expression '>' expression {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = "int";
        compiler.addInstruction($$->place, $1->place, ">", $3->place);
        delete $1;
        delete $3;
    }
    | expression {
        $$ = $1;
    }
    ;

if_head:
    IF '(' condition ')' {
        $$ = new ControlLabels;
        $$->first = compiler.newLabel();
        compiler.addInstruction($$->first, $3->place, "ifFalse", "");
        delete $3;
    }
    ;

if_else_head:
    if_head statement ELSE {
        $$ = new ControlLabels;
        $$->first = compiler.newLabel();
        compiler.addInstruction($$->first, "", "goto", "");
        compiler.addInstruction($1->first, "", "label", "");
        delete $1;
    }
    ;

if_statement:
    if_head statement %prec IFX {
        compiler.addInstruction($1->first, "", "label", "");
        delete $1;
    }
    | if_else_head statement {
        compiler.addInstruction($1->first, "", "label", "");
        delete $1;
    }
    ;

while_open:
    WHILE '(' {
        $$ = new ControlLabels;
        $$->first = compiler.newLabel();
        compiler.addInstruction($$->first, "", "label", "");
    }
    ;

while_head:
    while_open condition ')' {
        $$ = $1;
        $$->second = compiler.newLabel();
        compiler.addInstruction($$->second, $2->place, "ifFalse", "");
        delete $2;
    }
    ;

while_statement:
    while_head statement {
        compiler.addInstruction($1->first, "", "goto", "");
        compiler.addInstruction($1->second, "", "label", "");
        delete $1;
    }
    ;

class_declaration:
    CLASS ID '{' class_members '}' ';' {
        delete $2;
    }
    ;

class_members:
    %empty
    | class_members INT ID ';' {
        delete $3;
    }
    | class_members FLOAT ID ';' {
        delete $3;
    }
    ;

expression:
    NUMBER {
        $$ = new Expression;
        $$->place = *$1;
        $$->type = "int";
        delete $1;
    }
    | FLOAT_NUMBER {
        $$ = new Expression;
        $$->place = *$1;
        $$->type = "float";
        delete $1;
    }
    | ID {
        std::string name = *$1;
        $$ = new Expression;
        $$->place = name;
        $$->type = compiler.checkVariable(name)
            ? compiler.getVariableType(name) : "int";
        delete $1;
    }
    | expression '+' expression {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = ($1->type == "float" || $3->type == "float")
            ? "float" : "int";
        compiler.addInstruction($$->place, $1->place, "+", $3->place);
        delete $1;
        delete $3;
    }
    | expression '-' expression {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = ($1->type == "float" || $3->type == "float")
            ? "float" : "int";
        compiler.addInstruction($$->place, $1->place, "-", $3->place);
        delete $1;
        delete $3;
    }
    | expression '*' expression {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = ($1->type == "float" || $3->type == "float")
            ? "float" : "int";
        compiler.addInstruction($$->place, $1->place, "*", $3->place);
        delete $1;
        delete $3;
    }
    | expression '/' expression {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = "float";
        compiler.addInstruction($$->place, $1->place, "/", $3->place);
        delete $1;
        delete $3;
    }
    | '-' expression %prec UMINUS {
        $$ = new Expression;
        $$->place = compiler.newTemporary();
        $$->type = $2->type;
        compiler.addInstruction($$->place, "0", "-", $2->place);
        delete $2;
    }
    | '(' expression ')' {
        $$ = $2;
    }
    ;

%%

void yyerror(const char* message) {
    std::cerr << "Syntax Error: " << message << "\n";
    compiler.syntaxErrors++;
}

    

