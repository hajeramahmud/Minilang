
#include "java_optimizer.h"

#include <iostream>
#include <sstream>
#include <iomanip>
#include <cmath>
#include <cstdlib>
#include <cctype>
#include <queue>
#include <unordered_map>
#include <vector>
#include <string>

using namespace std;

// =====================================
// Remove Extra Spaces
// =====================================

string JavaTACOptimizer::trim(const string& text)
{
    size_t start = text.find_first_not_of(" \t");

    if (start == string::npos)
        return "";

    size_t end = text.find_last_not_of(" \t");

    return text.substr(start, end - start + 1);
}

// =====================================
// Check Numeric Value
// =====================================

bool JavaTACOptimizer::isNumber(const string& text)
{
    if (text.empty())
        return false;

    char* end = nullptr;

    strtod(text.c_str(), &end);

    return end != text.c_str() && *end == '\0';
}

// =====================================
// Constant Propagation
// =====================================

string JavaTACOptimizer::replaceConstant(const string& value)
{
    auto it = constants.find(value);

    if (it != constants.end())
        return it->second;

    return value;
}

// =====================================
// Constant Folding
// =====================================

bool JavaTACOptimizer::foldExpression(
    const string& left,
    const string& operation,
    const string& right,
    string& result)
{
    // Comparison operations
    if (operation == "==" || operation == "!=" ||
        operation == "<"  || operation == "<=" ||
        operation == ">"  || operation == ">=")
    {
        if (!isNumber(left) || !isNumber(right))
            return false;

        double a = stod(left);
        double b = stod(right);

        bool answer = false;

        if (operation == "==") answer = (a == b);
        if (operation == "!=") answer = (a != b);
        if (operation == "<")  answer = (a < b);
        if (operation == "<=") answer = (a <= b);
        if (operation == ">")  answer = (a > b);
        if (operation == ">=") answer = (a >= b);

        result = answer ? "true" : "false";

        return true;
    }

    if (!isNumber(left) || !isNumber(right))
        return false;

    double a = stod(left);
    double b = stod(right);
    double answer = 0;

    if (operation == "+")
        answer = a + b;

    else if (operation == "-")
        answer = a - b;

    else if (operation == "*")
        answer = a * b;

    else if (operation == "/")
    {
        if (b == 0)
            return false;

        if (left.find_first_of(".eE") == string::npos &&
            right.find_first_of(".eE") == string::npos)
        {
            answer = static_cast<long long>(a) /
                     static_cast<long long>(b);
        }
        else
        {
            answer = a / b;
        }
    }

    else if (operation == "%")
    {
        if (b == 0 ||
            left.find_first_of(".eE") != string::npos ||
            right.find_first_of(".eE") != string::npos)
            return false;

        answer = static_cast<long long>(a) %
                 static_cast<long long>(b);
    }

    else
        return false;

    if (!isfinite(answer))
        return false;

    ostringstream output;

    // Preserve floating-point representation.
    // Example: 2.5 * 2 becomes 5.0, not 5.

    bool floatingPointExpression =
        left.find_first_of(".eE") != string::npos ||
        right.find_first_of(".eE") != string::npos;

    if (floor(answer) == answer)
    {
        if (floatingPointExpression)
            output << fixed << setprecision(1) << answer;
        else
            output << fixed << setprecision(0) << answer;
    }
    else
    {
        output << setprecision(12) << answer;
    }

    result = output.str();

    return true;
}

// =====================================
// Algebraic Simplification
// =====================================

bool JavaTACOptimizer::simplifyExpression(
    const string& left,
    const string& operation,
    const string& right,
    string& result)
{
    if (operation == "+")
    {
        if (right == "0")
        {
            result = left;
            return true;
        }

        if (left == "0")
        {
            result = right;
            return true;
        }
    }

    if (operation == "-")
    {
        if (right == "0")
        {
            result = left;
            return true;
        }
    }

    if (operation == "*")
    {
        if (left == "0" || right == "0")
        {
            result = "0";
            return true;
        }

        if (left == "1")
        {
            result = right;
            return true;
        }

        if (right == "1")
        {
            result = left;
            return true;
        }
    }

    if (operation == "/")
    {
        if (right == "1")
        {
            result = left;
            return true;
        }
    }

    if (operation == "%")
    {
        if (right == "1")
        {
            result = "0";
            return true;
        }
    }

    return false;
}

// =====================================
// Unreachable Code Elimination
// CFG-Based Reachability
// =====================================

vector<string> JavaTACOptimizer::eliminateUnreachableCode(
    const vector<string>& code)
{
    vector<vector<string>> blocks;
    vector<string> currentBlock;

    // Divide TAC into basic blocks
    for (const string& instruction : code)
    {
        string line = trim(instruction);

        if (line.empty())
            continue;

        // A label starts a new basic block
        if (line.back() == ':' && !currentBlock.empty())
        {
            blocks.push_back(currentBlock);
            currentBlock.clear();
        }

        currentBlock.push_back(line);

        // Jump instructions end a basic block
        if (line.rfind("GOTO ", 0) == 0 ||
            line.rfind("IF_FALSE_GOTO ", 0) == 0)
        {
            blocks.push_back(currentBlock);
            currentBlock.clear();
        }
    }

    if (!currentBlock.empty())
        blocks.push_back(currentBlock);

    if (blocks.empty())
        return {};

    // Map labels to basic block indexes
    unordered_map<string, int> labelMap;

    for (int i = 0; i < (int)blocks.size(); i++)
    {
        if (!blocks[i].empty() &&
            blocks[i][0].back() == ':')
        {
            string label = blocks[i][0].substr(
                0, blocks[i][0].size() - 1
            );

            labelMap[label] = i;
        }
    }

    // Find reachable blocks
    vector<bool> reachable(blocks.size(), false);

    queue<int> pending;

    reachable[0] = true;
    pending.push(0);

    while (!pending.empty())
    {
        int index = pending.front();
        pending.pop();

        string last = blocks[index].back();

        vector<int> successors;

        // Unconditional jump
        if (last.rfind("GOTO ", 0) == 0)
        {
            string target = trim(last.substr(5));

            if (labelMap.count(target))
                successors.push_back(labelMap[target]);
        }

        // Conditional jump
        else if (last.rfind("IF_FALSE_GOTO ", 0) == 0)
        {
            string content = last.substr(14);

            size_t comma = content.find(',');

            if (comma != string::npos)
            {
                string target = trim(
                    content.substr(comma + 1)
                );

                if (labelMap.count(target))
                    successors.push_back(labelMap[target]);
            }

            // Normal fall-through path
            if (index + 1 < (int)blocks.size())
                successors.push_back(index + 1);
        }

        // Normal execution
        else
        {
            if (index + 1 < (int)blocks.size())
                successors.push_back(index + 1);
        }

        // Mark reachable blocks
        for (int next : successors)
        {
            if (!reachable[next])
            {
                reachable[next] = true;
                pending.push(next);
            }
        }
    }

    // Keep only reachable blocks
    vector<string> result;

    for (int i = 0; i < (int)blocks.size(); i++)
    {
        if (reachable[i])
        {
            for (const string& instruction : blocks[i])
                result.push_back(instruction);
        }
    }

    return result;
}

// =====================================
// Main Optimization Function
// =====================================

vector<string> JavaTACOptimizer::optimize(
    const vector<string>& instructions)
{
    optimizedCode.clear();
    constants.clear();

    for (const string& originalLine : instructions)
    {
        string line = trim(originalLine);

        if (line.empty())
            continue;

        // Label
        if (line.back() == ':')
        {
            optimizedCode.push_back(line);
            constants.clear();
            continue;
        }

        // Unconditional jump
        if (line.rfind("GOTO ", 0) == 0)
        {
            optimizedCode.push_back(line);
            constants.clear();
            continue;
        }

        // Conditional jump optimization
        if (line.rfind("IF_FALSE_GOTO ", 0) == 0)
        {
            string content = line.substr(14);

            size_t comma = content.find(',');

            if (comma != string::npos)
            {
                string condition = trim(
                    content.substr(0, comma)
                );

                string target = trim(
                    content.substr(comma + 1)
                );

                condition = replaceConstant(condition);

                // Always true: remove conditional jump
                if (condition == "true")
                {
                    // No jump needed
                }

                // Always false: unconditional jump
                else if (condition == "false")
                {
                    optimizedCode.push_back(
                        "GOTO " + target
                    );
                }

                // Unknown condition
                else
                {
                    optimizedCode.push_back(
                        "IF_FALSE_GOTO " +
                        condition + ", " + target
                    );
                }
            }
            else
            {
                optimizedCode.push_back(line);
            }

            constants.clear();
            continue;
        }

        // PRINT instruction
        if (line.rfind("PRINT ", 0) == 0)
        {
            string value = trim(line.substr(6));

            value = replaceConstant(value);

            optimizedCode.push_back("PRINT " + value);

            continue;
        }

        // Assignment or expression
        size_t equalPosition = line.find('=');

        if (equalPosition == string::npos)
        {
            optimizedCode.push_back(line);
            continue;
        }

        string variable = trim(
            line.substr(0, equalPosition)
        );

        string expression = trim(
            line.substr(equalPosition + 1)
        );

        istringstream input(expression);

        string left, operation, right, extra;

        input >> left;

        // Simple assignment
        if (!(input >> operation))
        {
            left = replaceConstant(left);

            optimizedCode.push_back(
                variable + " = " + left
            );

            constants.erase(variable);

            if (isNumber(left) ||
                left == "true" ||
                left == "false")
            {
                constants[variable] = left;
            }

            continue;
        }

        // Binary expression
        input >> right;

        if (input >> extra)
        {
            optimizedCode.push_back(line);
            constants.erase(variable);
            continue;
        }

        left = replaceConstant(left);
        right = replaceConstant(right);

        string result;

        // Constant folding
        if (foldExpression(
            left, operation, right, result))
        {
            optimizedCode.push_back(
                variable + " = " + result
            );

            constants[variable] = result;

            continue;
        }

        // Algebraic simplification
        if (simplifyExpression(
            left, operation, right, result))
        {
            optimizedCode.push_back(
                variable + " = " + result
            );

            constants.erase(variable);

            if (isNumber(result) ||
                result == "true" ||
                result == "false")
            {
                constants[variable] = result;
            }

            continue;
        }

        // Keep expression
        optimizedCode.push_back(
            variable + " = " +
            left + " " + operation + " " + right
        );

        constants.erase(variable);
    }

    // Remove unreachable basic blocks
    optimizedCode = eliminateUnreachableCode(
        optimizedCode
    );

    return optimizedCode;
}

// =====================================
// Display Optimized TAC
// =====================================

void JavaTACOptimizer::printOptimizedCode() const
{
    cout << "\n===== OPTIMIZED JAVA THREE ADDRESS CODE =====\n";

    for (const string& instruction : optimizedCode)
    {
        cout << instruction << endl;
    }
}

// =====================================
// Reset Optimizer
// =====================================

void JavaTACOptimizer::reset()
{
    optimizedCode.clear();
    constants.clear();
}