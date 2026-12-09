
#include "cpp_compiler.hpp"

#include <iostream>
#include <fstream>
#include <sstream>
#include <iomanip>
#include <cstdlib>
#include <cmath>

Compiler compiler;

// Check whether a string represents a number.
static bool isNumber(const std::string& value, double& number)
{
    if (value.empty()) {
        return false;
    }

    char* end = nullptr;
    number = std::strtod(value.c_str(), &end);

    return end != value.c_str() && *end == '\0';
}

// Declare a variable and check for duplicate declarations.
bool Compiler::declareVariable(const std::string& name,
                               const std::string& type)
{
    if (symbols.find(name) != symbols.end()) {
        std::cerr << "Semantic Error: Variable '"
                  << name << "' is already declared.\n";

        semanticErrors++;
        return false;
    }

    Symbol symbol;
    symbol.name = name;
    symbol.type = type;

    symbols[name] = symbol;

    return true;
}

// Check whether a variable has been declared.
bool Compiler::checkVariable(const std::string& name)
{
    if (symbols.find(name) == symbols.end()) {
        std::cerr << "Semantic Error: Variable '"
                  << name << "' is not declared.\n";

        semanticErrors++;
        return false;
    }

    return true;
}

// Return the declared type of a variable.
std::string Compiler::getVariableType(const std::string& name)
{
    auto it = symbols.find(name);

    if (it == symbols.end()) {
        return "";
    }

    return it->second.type;
}

// Generate a new temporary variable.
std::string Compiler::newTemporary()
{
    temporaryCount++;

    return "temp" + std::to_string(temporaryCount);
}

// Add one three-address-code instruction.
void Compiler::addInstruction(const std::string& result,
                              const std::string& arg1,
                              const std::string& op,
                              const std::string& arg2)
{
    Instruction instruction;

    instruction.result = result;
    instruction.arg1 = arg1;
    instruction.op = op;
    instruction.arg2 = arg2;

    tac.push_back(instruction);
}

// Display the generated three-address code.
void Compiler::printTAC()
{
    std::cout << "\nThree Address Code:\n";

    for (const auto& instruction : tac) {

        if (instruction.op.empty()) {
            std::cout << instruction.result
                      << " = "
                      << instruction.arg1
                      << "\n";
        }
        else if (instruction.op == "print") {
            std::cout << "print "
                      << instruction.arg1
                      << "\n";
        }
        else {
            std::cout << instruction.result
                      << " = "
                      << instruction.arg1
                      << " "
                      << instruction.op
                      << " "
                      << instruction.arg2
                      << "\n";
        }
    }
}

// Perform constant folding optimization.
void Compiler::optimize()
{
    std::cout << "\nRunning constant folding optimization...\n";

    for (auto& instruction : tac) {

        if (instruction.op.empty() ||
            instruction.op == "print") {
            continue;
        }

        double left = 0;
        double right = 0;

        bool leftIsNumber = isNumber(instruction.arg1, left);
        bool rightIsNumber = isNumber(instruction.arg2, right);

        if (!leftIsNumber || !rightIsNumber) {
            continue;
        }

        double result = 0;
        bool canFold = true;

        if (instruction.op == "+") {
            result = left + right;
        }
        else if (instruction.op == "-") {
            result = left - right;
        }
        else if (instruction.op == "*") {
            result = left * right;
        }
        else if (instruction.op == "/") {
            if (right == 0) {
                std::cerr << "Optimization Error: Division by zero.\n";
                semanticErrors++;
                continue;
            }

            result = left / right;
        }
        else {
            canFold = false;
        }

        if (canFold) {
            std::ostringstream output;
            output << std::setprecision(15) << result;

            instruction.arg1 = output.str();
            instruction.op = "";
            instruction.arg2 = "";
        }
    }

    std::cout << "Constant folding completed.\n";
}

// Generate executable C++ target code.
void Compiler::generateTargetCode(const std::string& filename)
{
    std::ofstream output(filename);

    if (!output.is_open()) {
        std::cerr << "Error: Could not create target file.\n";
        return;
    }

    output << "#include <iostream>\n";
    output << "using namespace std;\n\n";
    output << "int main() {\n";

    // Declare source-program variables.
    for (const auto& entry : symbols) {
        const Symbol& symbol = entry.second;

        if (symbol.type == "int") {
            output << "    int " << symbol.name << " = 0;\n";
        }
        else {
            output << "    double " << symbol.name << " = 0.0;\n";
        }
    }

    // Declare temporary variables.
    for (int i = 1; i <= temporaryCount; i++) {
        output << "    double temp" << i << " = 0.0;\n";
    }

    output << "\n";

    // Translate TAC instructions into C++ statements.
    for (const auto& instruction : tac) {

        if (instruction.op.empty()) {
            output << "    "
                   << instruction.result
                   << " = "
                   << instruction.arg1
                   << ";\n";
        }
        else if (instruction.op == "print") {
            output << "    cout << "
                   << instruction.arg1
                   << " << endl;\n";
        }
        else {
            output << "    "
                   << instruction.result
                   << " = "
                   << instruction.arg1
                   << " "
                   << instruction.op
                   << " "
                   << instruction.arg2
                   << ";\n";
        }
    }

    output << "\n    return 0;\n";
    output << "}\n";

    output.close();

    std::cout << "Target C++ code generated: "
              << filename << "\n";
}
