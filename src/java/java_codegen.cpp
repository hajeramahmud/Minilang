#include "java_codegen.h"
#include "java_codegen_bridge.h"
#include "java_optimizer.h"

#include <iostream>
#include <string>
#include <vector>
#include <cstdlib>
#include <cstring>

using namespace std;

// =====================================
// JavaCodeGenerator Implementation
// =====================================

JavaCodeGenerator::JavaCodeGenerator()
{
    tempCount = 0;
    labelCount = 0;
}

string JavaCodeGenerator::newTemp()
{
    tempCount++;
    return "t" + to_string(tempCount);
}

string JavaCodeGenerator::newLabel()
{
    labelCount++;
    return "L" + to_string(labelCount);
}

void JavaCodeGenerator::emit(const string& instruction)
{
    instructions.push_back(instruction);
}

string JavaCodeGenerator::generateArithmetic(
    const string& left,
    const string& operation,
    const string& right)
{
    string temp = newTemp();

    emit(temp + " = " + left + " " +
         operation + " " + right);

    return temp;
}

string JavaCodeGenerator::generateComparison(
    const string& left,
    const string& operation,
    const string& right)
{
    string temp = newTemp();

    emit(temp + " = " + left + " " +
         operation + " " + right);

    return temp;
}

void JavaCodeGenerator::generateAssignment(
    const string& variable,
    const string& value)
{
    emit(variable + " = " + value);
}

void JavaCodeGenerator::generatePrint(const string& value)
{
    emit("PRINT " + value);
}

void JavaCodeGenerator::generateLabel(const string& label)
{
    emit(label + ":");
}

void JavaCodeGenerator::generateGoto(const string& label)
{
    emit("GOTO " + label);
}

void JavaCodeGenerator::generateIfFalseGoto(
    const string& condition,
    const string& label)
{
    emit("IF_FALSE_GOTO " + condition + ", " + label);
}

const vector<string>& JavaCodeGenerator::getInstructions() const
{
    return instructions;
}

void JavaCodeGenerator::printTAC() const
{
    cout << "\n===== JAVA THREE ADDRESS CODE =====\n";

    for (const string& instruction : instructions)
    {
        cout << instruction << endl;
    }
}

void JavaCodeGenerator::reset()
{
    instructions.clear();
    tempCount = 0;
    labelCount = 0;
}

// =====================================
// Shared Generator for Java Parser
// =====================================

static JavaCodeGenerator generator;

// Reset TAC
extern "C" void tacReset(void)
{
    generator.reset();
}

// Generate arithmetic TAC
extern "C" char *tacArithmetic(
    const char *left,
    const char *operation,
    const char *right)
{
    string result = generator.generateArithmetic(
        left, operation, right
    );

    char *copy = (char *)malloc(result.length() + 1);

    if (copy != NULL)
        strcpy(copy, result.c_str());

    return copy;
}

// Generate comparison TAC
extern "C" char *tacComparison(
    const char *left,
    const char *operation,
    const char *right)
{
    string result = generator.generateComparison(
        left, operation, right
    );

    char *copy = (char *)malloc(result.length() + 1);

    if (copy != NULL)
        strcpy(copy, result.c_str());

    return copy;
}

// Generate assignment TAC
extern "C" void tacAssignment(
    const char *variable,
    const char *value)
{
    generator.generateAssignment(variable, value);
}

// Generate PRINT TAC
extern "C" void tacPrintValue(const char *value)
{
    generator.generatePrint(value);
}

// Generate new label
extern "C" char *tacNewLabel(void)
{
    string result = generator.newLabel();

    char *copy = (char *)malloc(result.length() + 1);

    if (copy != NULL)
        strcpy(copy, result.c_str());

    return copy;
}

// Generate LABEL
extern "C" void tacGenerateLabel(const char *label)
{
    generator.generateLabel(label);
}

// Generate GOTO
extern "C" void tacGenerateGoto(const char *label)
{
    generator.generateGoto(label);
}

// Generate IF_FALSE_GOTO
extern "C" void tacGenerateIfFalseGoto(
    const char *condition,
    const char *label)
{
    generator.generateIfFalseGoto(condition, label);
}

// Display original TAC
extern "C" void tacDisplay(void)
{
    generator.printTAC();
}

// =====================================
// TAC Optimization Integration
// =====================================

extern "C" void tacOptimizeDisplay(void)
{
    JavaTACOptimizer optimizer;

    vector<string> optimized =
        optimizer.optimize(generator.getInstructions());

    cout << "\n===== OPTIMIZED JAVA THREE ADDRESS CODE =====\n";

    for (const string& instruction : optimized)
    {
        cout << instruction << endl;
    }
}
