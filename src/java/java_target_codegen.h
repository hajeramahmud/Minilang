#ifndef JAVA_TARGET_CODEGEN_H
#define JAVA_TARGET_CODEGEN_H

#include <string>
#include <vector>
#include <unordered_map>

class JavaTargetCodeGenerator
{
public:
    std::string generate(
        const std::vector<std::string>& optimizedTAC
    );

    std::string generate(
        const std::vector<std::string>& optimizedTAC,
        const std::unordered_map<std::string, int>& variableTypes
    );

    bool generateFile(
        const std::vector<std::string>& optimizedTAC,
        const std::string& outputFile
    );

    bool generateFile(
        const std::vector<std::string>& optimizedTAC,
        const std::unordered_map<std::string, int>& variableTypes,
        const std::string& outputFile
    );

private:
    std::string trim(const std::string& text);

    bool isNumber(const std::string& text);

    std::string javaExpression(const std::string& expression);

    std::string getJavaType(int type);
};

#endif