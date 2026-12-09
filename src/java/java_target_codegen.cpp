#include "java_target_codegen.h"

#include <fstream>
#include <sstream>
#include <string>
#include <vector>
#include <unordered_map>
#include <unordered_set>
#include <regex>

using namespace std;

// =====================================
// Remove Extra Spaces
// =====================================

string JavaTargetCodeGenerator::trim(const string& text)
{
    size_t start = text.find_first_not_of(" \t\r\n");

    if (start == string::npos)
        return "";

    size_t end = text.find_last_not_of(" \t\r\n");

    return text.substr(start, end - start + 1);
}

// =====================================
// Check Numeric Value
// =====================================

bool JavaTargetCodeGenerator::isNumber(const string& text)
{
    if (text.empty())
        return false;

    try
    {
        size_t position = 0;
        stod(text, &position);

        return position == text.size();
    }
    catch (...)
    {
        return false;
    }
}

// =====================================
// Convert DataType to Java Type
// =====================================

string JavaTargetCodeGenerator::getJavaType(int type)
{
    switch (type)
    {
        case 0:
            return "int";

        case 1:
            return "float";

        case 2:
            return "char";

        case 3:
            return "boolean";

        default:
            return "double";
    }
}

// =====================================
// Java Expression
// =====================================

string JavaTargetCodeGenerator::javaExpression(
    const string& expression)
{
    return trim(expression);
}

// =====================================
// Generate Without Type Metadata
// Compatibility Function
// =====================================

string JavaTargetCodeGenerator::generate(
    const vector<string>& optimizedTAC)
{
    unordered_map<string, int> emptyTypes;

    return generate(optimizedTAC, emptyTypes);
}

// =====================================
// Generate Java Target Code
// =====================================

string JavaTargetCodeGenerator::generate(
    const vector<string>& optimizedTAC,
    const unordered_map<string, int>& declaredTypes)
{
    stringstream output;

    unordered_map<string, int> labels;
    unordered_map<string, string> variableTypes;
    unordered_set<string> variables;

    regex identifier("[A-Za-z_][A-Za-z0-9_]*");

    // =================================
    // First: Copy Known Type Information
    // =================================

    for (const auto& entry : declaredTypes)
    {
        variableTypes[entry.first] =
            getJavaType(entry.second);

        variables.insert(entry.first);
    }

    // =================================
    // First Pass: Collect Labels/Variables
    // =================================

    for (int i = 0; i < (int)optimizedTAC.size(); i++)
    {
        string line = trim(optimizedTAC[i]);

        if (line.empty())
            continue;

        // Labels
        if (line.back() == ':')
        {
            string label = line.substr(0, line.size() - 1);
            labels[label] = i;
            continue;
        }

        // GOTO
        if (line.rfind("GOTO ", 0) == 0)
            continue;

        // Conditional Jump
        if (line.rfind("IF_FALSE_GOTO ", 0) == 0)
        {
            string content = line.substr(14);

            size_t comma = content.find(',');

            if (comma != string::npos)
            {
                string condition =
                    trim(content.substr(0, comma));

                variables.insert(condition);

                if (variableTypes.find(condition) ==
                    variableTypes.end())
                {
                    variableTypes[condition] = "boolean";
                }
            }

            continue;
        }

        // PRINT
        if (line.rfind("PRINT ", 0) == 0)
        {
            string value = trim(line.substr(6));

            if (!isNumber(value) &&
                value != "true" &&
                value != "false" &&
                value.size() < 2)
            {
                variables.insert(value);
            }
            else if (!isNumber(value) &&
                     value != "true" &&
                     value != "false" &&
                     value.front() != '\'')
            {
                variables.insert(value);
            }

            continue;
        }

        // Assignment
        size_t equalPosition = line.find('=');

        if (equalPosition != string::npos)
        {
            string left =
                trim(line.substr(0, equalPosition));

            string right =
                trim(line.substr(equalPosition + 1));

            variables.insert(left);

            // Infer boolean when metadata is unavailable
            if (variableTypes.find(left) ==
                variableTypes.end())
            {
                if (right == "true" ||
                    right == "false" ||
                    right.find("==") != string::npos ||
                    right.find("!=") != string::npos ||
                    right.find("<") != string::npos ||
                    right.find(">") != string::npos)
                {
                    variableTypes[left] = "boolean";
                }
                else
                {
                    variableTypes[left] = "double";
                }
            }

            // Remove character literals before identifier search
            string searchableRight = right;

            searchableRight = regex_replace(
                searchableRight,
                regex("'([^'\\\\]|\\\\.)*'"),
                " "
            );

            // Collect identifiers in expression
            for (
                sregex_iterator it(
                    searchableRight.begin(),
                    searchableRight.end(),
                    identifier
                ),
                end;
                it != end;
                ++it
            )
            {
                string name = it->str();

                if (name != "true" &&
                    name != "false")
                {
                    variables.insert(name);
                }
            }
        }
    }

    // =================================
    // Generate Java Class
    // =================================

    output << "public class GeneratedProgram {\n";

    // =================================
    // Declare Variables
    // =================================

    for (const string& variable : variables)
    {
        string type = "double";

        if (variableTypes.find(variable) !=
            variableTypes.end())
        {
            type = variableTypes[variable];
        }

        output << "    static " << type << " "
               << variable << ";\n";
    }

    output << "\n";

    // =================================
    // Main Method
    // =================================

    output << "    public static void main(String[] args) {\n";

    output << "        int pc = 0;\n";

    output << "        while (pc >= 0 && pc < "
           << optimizedTAC.size() << ") {\n";

    output << "            switch (pc) {\n";

    // =================================
    // Second Pass: Generate Instructions
    // =================================

    for (int i = 0; i < (int)optimizedTAC.size(); i++)
    {
        string line = trim(optimizedTAC[i]);

        output << "                case " << i << ": {\n";

        // Empty Instruction
        if (line.empty())
        {
            output << "                    pc++;\n";
        }

        // Label
        else if (line.back() == ':')
        {
            output << "                    pc++;\n";
        }

        // GOTO
        else if (line.rfind("GOTO ", 0) == 0)
        {
            string target = trim(line.substr(5));

            if (labels.find(target) != labels.end())
            {
                output << "                    pc = "
                       << labels[target] << ";\n";
            }
            else
            {
                output << "                    pc = -1;\n";
            }
        }

        // IF_FALSE_GOTO
        else if (line.rfind("IF_FALSE_GOTO ", 0) == 0)
        {
            string content = line.substr(14);

            size_t comma = content.find(',');

            if (comma != string::npos)
            {
                string condition =
                    trim(content.substr(0, comma));

                string target =
                    trim(content.substr(comma + 1));

                if (labels.find(target) != labels.end())
                {
                    output << "                    if (!("
                           << condition << ")) {\n";

                    output << "                        pc = "
                           << labels[target] << ";\n";

                    output << "                    } else {\n";
                    output << "                        pc++;\n";
                    output << "                    }\n";
                }
                else
                {
                    output << "                    pc = -1;\n";
                }
            }
            else
            {
                output << "                    pc++;\n";
            }
        }

        // PRINT
        else if (line.rfind("PRINT ", 0) == 0)
        {
            string value = trim(line.substr(6));

            output << "                    System.out.println("
                   << value << ");\n";

            output << "                    pc++;\n";
        }

        // Assignment
        else
        {
            size_t equalPosition = line.find('=');

            if (equalPosition != string::npos)
            {
                string left =
                    trim(line.substr(0, equalPosition));

                string right =
                    trim(line.substr(equalPosition + 1));

                string type = "double";

                if (variableTypes.find(left) !=
                    variableTypes.end())
                {
                    type = variableTypes[left];
                }

                // Cast numeric expressions to declared type
                if (type == "int")
                {
                    output << "                    "
                           << left << " = (int)("
                           << javaExpression(right) << ");\n";
                }
                else if (type == "float")
                {
                    output << "                    "
                           << left << " = (float)("
                           << javaExpression(right) << ");\n";
                }
                else
                {
                    output << "                    "
                           << left << " = "
                           << javaExpression(right) << ";\n";
                }
            }

            output << "                    pc++;\n";
        }

        output << "                    break;\n";
        output << "                }\n";
    }

    // =================================
    // Default Case
    // =================================

    output << "                default:\n";
    output << "                    pc = -1;\n";
    output << "                    break;\n";

    output << "            }\n";
    output << "        }\n";

    output << "    }\n";
    output << "}\n";

    return output.str();
}

// =====================================
// Generate Java File (Compatibility)
// =====================================

bool JavaTargetCodeGenerator::generateFile(
    const vector<string>& optimizedTAC,
    const string& outputFile)
{
    unordered_map<string, int> emptyTypes;

    return generateFile(
        optimizedTAC,
        emptyTypes,
        outputFile
    );
}

// =====================================
// Generate Java File With Type Metadata
// =====================================

bool JavaTargetCodeGenerator::generateFile(
    const vector<string>& optimizedTAC,
    const unordered_map<string, int>& variableTypes,
    const string& outputFile)
{
    ofstream file(outputFile);

    if (!file.is_open())
        return false;

    file << generate(optimizedTAC, variableTypes);

    return file.good();
}