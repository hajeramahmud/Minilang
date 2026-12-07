#ifndef JAVA_CODEGEN_H
#define JAVA_CODEGEN_H

#include <string>
#include <vector>
#include <unordered_map>

class JavaCodeGenerator
{
private:
    std::vector<std::string> instructions;
    std::unordered_map<std::string, int> variableTypes;

    int tempCount;
    int labelCount;

public:
    JavaCodeGenerator();

    std::string newTemp();
    std::string newLabel();

    void emit(const std::string& instruction);

    void registerVariableType(
        const std::string& variable,
        int type
    );

    std::string generateArithmetic(
        const std::string& left,
        const std::string& operation,
        const std::string& right,
        int resultType
    );

    std::string generateComparison(
        const std::string& left,
        const std::string& operation,
        const std::string& right
    );

    void generateAssignment(
        const std::string& variable,
        const std::string& value
    );

    void generatePrint(const std::string& value);

    void generateLabel(const std::string& label);
    void generateGoto(const std::string& label);

    void generateIfFalseGoto(
        const std::string& condition,
        const std::string& label
    );

    const std::vector<std::string>& getInstructions() const;

    const std::unordered_map<std::string, int>&
    getVariableTypes() const;

    void printTAC() const;
    void reset();
};

#endif