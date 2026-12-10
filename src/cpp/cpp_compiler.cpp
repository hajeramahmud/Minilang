
#include "cpp_compiler.hpp"
#include <iostream>
#include <fstream>
#include <cstdlib>

Compiler compiler;

static bool isNumber(const std::string& value) {
    if (value.empty()) return false;
    char* end = nullptr;
    std::strtod(value.c_str(), &end);
    return end != value.c_str() && *end == '\0';
}

bool Compiler::declareVariable(const std::string& name,
                               const std::string& type) {
    if (symbols.count(name)) {
        semanticErrors++;
        std::cerr << "Semantic Error: Variable already declared: " << name << "\n";
        return false;
    }

    symbols[name] = {name, type, 0};
    return true;
}

bool Compiler::declareArray(const std::string& name,
                            const std::string& type,
                            int size) {
    if (size <= 0 || symbols.count(name)) {
        semanticErrors++;
        std::cerr << "Semantic Error: Invalid or duplicate array: " << name << "\n";
        return false;
    }

    symbols[name] = {name, type, size};
    return true;
}

bool Compiler::checkVariable(const std::string& name) {
    return symbols.count(name) > 0;
}

std::string Compiler::getVariableType(const std::string& name) {
    if (!checkVariable(name)) {
        semanticErrors++;
        std::cerr << "Semantic Error: Undeclared variable: " << name << "\n";
        return "";
    }
    return symbols[name].type;
}

std::string Compiler::newTemporary() {
    return "t" + std::to_string(++temporaryCount);
}

std::string Compiler::newLabel() {
    return "L" + std::to_string(++labelCount);
}

void Compiler::addInstruction(const std::string& result,
                              const std::string& arg1,
                              const std::string& op,
                              const std::string& arg2) {
    tac.push_back({result, arg1, op, arg2});
}

void Compiler::printTAC() {
    for (const auto& instruction : tac) {
        if (instruction.op == "label") {
            std::cout << instruction.result << ":\n";
        } else if (instruction.op == "goto") {
            std::cout << "goto " << instruction.result << "\n";
        } else if (instruction.op == "ifFalse") {
            std::cout << "ifFalse " << instruction.arg1
                      << " goto " << instruction.result << "\n";
        } else if (instruction.op == "print") {
            std::cout << "print " << instruction.arg1 << "\n";
        } else if (instruction.op == "=") {
            std::cout << instruction.result << " = " << instruction.arg1 << "\n";
        } else if (instruction.op == "array") {
            std::cout << instruction.result << " = "
                      << instruction.arg1 << "[" << instruction.arg2 << "]\n";
        } else {
            std::cout << instruction.result << " = "
                      << instruction.arg1 << " " << instruction.op << " "
                      << instruction.arg2 << "\n";
        }
    }
}

void Compiler::optimize() {
    for (auto& instruction : tac) {
        if (instruction.op == "+" || instruction.op == "-" ||
            instruction.op == "*" || instruction.op == "/") {
            if (isNumber(instruction.arg1) && isNumber(instruction.arg2)) {
                double a = std::stod(instruction.arg1);
                double b = std::stod(instruction.arg2);
                double result = 0;

                if (instruction.op == "+") result = a + b;
                if (instruction.op == "-") result = a - b;
                if (instruction.op == "*") result = a * b;
                if (instruction.op == "/" && b != 0) result = a / b;

                if (instruction.op != "/" || b != 0) {
                    instruction.arg1 = std::to_string(result);
                    instruction.arg2.clear();
                    instruction.op = "=";
                }
            }
        }
    }
}

void Compiler::generateTargetCode(const std::string& filename) {
    std::ofstream out(filename);

    if (!out) {
        std::cerr << "Could not create target file.\n";
        return;
    }

    out << "#include <iostream>\n";
    out << "int main() {\n";

    for (const auto& entry : symbols) {
        const Symbol& symbol = entry.second;
        std::string type = symbol.type == "float" ? "float" : "int";

        if (symbol.arraySize > 0) {
            out << "    " << type << " " << symbol.name
                << "[" << symbol.arraySize << "] = {};\n";
        } else {
            out << "    " << type << " " << symbol.name << " = {};\n";
        }
    }

    for (int i = 1; i <= temporaryCount; i++) {
        out << "    double t" << i << " = 0;\n";
    }

    for (const auto& instruction : tac) {
        if (instruction.op == "label") {
            out << instruction.result << ":\n";
        } else if (instruction.op == "goto") {
            out << "    goto " << instruction.result << ";\n";
        } else if (instruction.op == "ifFalse") {
            out << "    if (!(" << instruction.arg1 << ")) goto "
                << instruction.result << ";\n";
        } else if (instruction.op == "print") {
            out << "    std::cout << " << instruction.arg1 << " << std::endl;\n";
        } else if (instruction.op == "=") {
            out << "    " << instruction.result << " = "
                << instruction.arg1 << ";\n";
        } else if (instruction.op == "array") {
            out << "    " << instruction.result << " = "
                << instruction.arg1 << "[" << instruction.arg2 << "];\n";
        } else {
            out << "    " << instruction.result << " = "
                << instruction.arg1 << " " << instruction.op << " "
                << instruction.arg2 << ";\n";
        }
    }

    out << "    return 0;\n";
    out << "}\n";
}



