#include "java_codegen.h"
#include "java_codegen_bridge.h"
#include "java_optimizer.h"
#include "java_target_codegen.h"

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

void JavaCodeGenerator::registerVariableType(
    const string& variable,
    int type)
{
    variableTypes[variable] = type;
}

string JavaCodeGenerator::generateArithmetic(
    const string& left,
    const string& operation,
    const string& right,
    int resultType)
{
    string temp = newTemp();

    registerVariableType(temp, resultType);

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

    // TYPE_BOOLEAN = 3
    registerVariableType(temp, 3);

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

const unordered_map<string, int>&
JavaCodeGenerator::getVariableTypes() const
{
    return variableTypes;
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
    variableTypes.clear();

    tempCount = 0;
    labelCount = 0;
}

// =====================================
// Shared Generator for Java Parser
// =====================================

static JavaCodeGenerator generator;

// =====================================
// Helper: Return allocated string
// =====================================

static char *copyString(const string& value)
{
    char *copy = (char *)malloc(value.length() + 1);

    if (copy != NULL)
        strcpy(copy, value.c_str());

    return copy;
}

// =====================================
// Reset TAC
// =====================================

extern "C" void tacReset(void)
{
    generator.reset();
}

// =====================================
// Register Variable Type
// =====================================

extern "C" void tacDeclareVariable(
    const char *variable,
    int type)
{
    if (variable != NULL)
        generator.registerVariableType(variable, type);
}

// =====================================
// Generate Typed Arithmetic TAC
// =====================================

extern "C" char *tacArithmeticTyped(
    const char *left,
    const char *operation,
    const char *right,
    int resultType)
{
    string result = generator.generateArithmetic(
        left,
        operation,
        right,
        resultType
    );

    return copyString(result);
}

// =====================================
// Generate Arithmetic TAC (Compatibility)
// =====================================

extern "C" char *tacArithmetic(
    const char *left,
    const char *operation,
    const char *right)
{
    return tacArithmeticTyped(
        left,
        operation,
        right,
        0
    );
}

// =====================================
// Generate Comparison TAC
// =====================================

extern "C" char *tacComparison(
    const char *left,
    const char *operation,
    const char *right)
{
    string result = generator.generateComparison(
        left,
        operation,
        right
    );

    return copyString(result);
}

// =====================================
// Generate Assignment TAC
// =====================================

extern "C" void tacAssignment(
    const char *variable,
    const char *value)
{
    generator.generateAssignment(variable, value);
}

// =====================================
// Generate PRINT TAC
// =====================================

extern "C" void tacPrintValue(const char *value)
{
    generator.generatePrint(value);
}

// =====================================
// Generate New Label
// =====================================

extern "C" char *tacNewLabel(void)
{
    string result = generator.newLabel();

    return copyString(result);
}

// =====================================
// Generate LABEL
// =====================================

extern "C" void tacGenerateLabel(const char *label)
{
    generator.generateLabel(label);
}

// =====================================
// Generate GOTO
// =====================================

extern "C" void tacGenerateGoto(const char *label)
{
    generator.generateGoto(label);
}

// =====================================
// Generate IF_FALSE_GOTO
// =====================================

extern "C" void tacGenerateIfFalseGoto(
    const char *condition,
    const char *label)
{
    generator.generateIfFalseGoto(condition, label);
}

// =====================================
// Display Original TAC
// =====================================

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

    JavaTargetCodeGenerator targetGenerator;

    cout << "\n===== JAVA TARGET CODE GENERATION =====\n";

    if (targetGenerator.generateFile(
    optimized,
    generator.getVariableTypes(),
    "output/GeneratedProgram.java"))
    {
        cout << "Target Java code generated successfully!\n";
        cout << "Output: output/GeneratedProgram.java\n";
    }
    else
    {
        cout << "Target Java code generation failed!\n";
    }
}
extern "C" void tacArrayDeclare(const char *name, int type)
{
    if (name == NULL) return;

    string javaType = (type == 0) ? "int" : "float";

    generator.emit("ARRAY_DECL|" + javaType + "|" + name);
}

extern "C" void tacArrayInitialize(
    const char *name,
    const char *values)
{
    if (name == NULL || values == NULL) return;

    generator.emit(
        "ARRAY_INIT|" + string(name) + "|" + string(values)
    );
}

extern "C" void tacArraySet(
    const char *name,
    const char *index,
    const char *value)
{
    if (!name || !index || !value) return;

    generator.emit(
        "ARRAY_SET|" + string(name) + "|" +
        string(index) + "|" + string(value)
    );
}

extern "C" char *tacArrayGet(
    const char *name,
    const char *index,
    int type)
{
    if (!name || !index) return NULL;

    string temp = generator.newTemp();
    generator.registerVariableType(temp, type);

    generator.emit(
        "ARRAY_GET|" + temp + "|" +
        string(name) + "|" + string(index)
    );

    return copyString(temp);
}

extern "C" char *tacArrayLength(const char *name)
{
    if (!name) return NULL;

    string temp = generator.newTemp();
    generator.registerVariableType(temp, 0);

    generator.emit(
        "ARRAY_LENGTH|" + temp + "|" + string(name)
    );

    return copyString(temp);
}
