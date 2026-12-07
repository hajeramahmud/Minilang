#ifndef JAVA_OPTIMIZER_H
#define JAVA_OPTIMIZER_H

#include <string>
#include <vector>
#include <unordered_map>

class JavaTACOptimizer
{
private:
    std::vector<std::string> optimizedCode;
    std::unordered_map<std::string, std::string> constants;
    std::vector<std::string> eliminateUnreachableCode(
    const std::vector<std::string>& code
   );

    std::string trim(const std::string& text);
    bool isNumber(const std::string& text);
    std::string replaceConstant(const std::string& value);

    bool foldExpression(
        const std::string& left,
        const std::string& operation,
        const std::string& right,
        std::string& result
    );

    bool simplifyExpression(
        const std::string& left,
        const std::string& operation,
        const std::string& right,
        std::string& result
    );

public:
    std::vector<std::string> optimize(
        const std::vector<std::string>& instructions
    );

    void printOptimizedCode() const;

    void reset();
};

#endif