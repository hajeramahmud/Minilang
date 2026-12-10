
#ifndef CPP_COMPILER_HPP
#define CPP_COMPILER_HPP

#include <cstdio>
#include <string>
#include <vector>
#include <unordered_map>

struct Symbol {
    std::string name;
    std::string type;
    int arraySize = 0;
};

struct Expression {
    std::string place;
    std::string type;
};

struct Instruction {
    std::string result;
    std::string arg1;
    std::string op;
    std::string arg2;
};

class Compiler {
public:
    std::unordered_map<std::string, Symbol> symbols;
    std::unordered_map<std::string, std::vector<Symbol>> classes;
    std::vector<Instruction> tac;

    int temporaryCount = 0;
    int labelCount = 0;
    int semanticErrors = 0;
    int syntaxErrors = 0;

    bool declareVariable(const std::string& name,
                         const std::string& type);

    bool declareArray(const std::string& name,
                      const std::string& type,
                      int size);

    bool checkVariable(const std::string& name);

    std::string getVariableType(const std::string& name);

    std::string newTemporary();
    std::string newLabel();

    void addInstruction(const std::string& result,
                        const std::string& arg1,
                        const std::string& op,
                        const std::string& arg2);

    void printTAC();
    void optimize();

    void generateTargetCode(const std::string& filename);
};

extern Compiler compiler;
extern FILE* yyin;

#endif

