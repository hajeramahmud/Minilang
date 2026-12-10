
#include "java_target_codegen.h"

#include <fstream>
#include <sstream>
#include <string>
#include <vector>
#include <unordered_map>
#include <unordered_set>
#include <regex>

using namespace std;

string JavaTargetCodeGenerator::trim(const string& text)
{
    size_t start = text.find_first_not_of(" \t\r\n");
    if (start == string::npos) return "";

    size_t end = text.find_last_not_of(" \t\r\n");
    return text.substr(start, end - start + 1);
}

bool JavaTargetCodeGenerator::isNumber(const string& text)
{
    if (text.empty()) return false;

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

string JavaTargetCodeGenerator::getJavaType(int type)
{
    switch (type)
    {
        case 0: return "int";
        case 1: return "float";
        case 2: return "char";
        case 3: return "boolean";
        default: return "double";
    }
}

string JavaTargetCodeGenerator::javaExpression(const string& expression)
{
    return trim(expression);
}

static vector<string> splitFields(const string& line)
{
    vector<string> fields;
    string field;
    stringstream stream(line);

    while (getline(stream, field, '|'))
        fields.push_back(field);

    return fields;
}

static bool isLiteral(const string& value)
{
    if (value == "true" || value == "false")
        return true;

    if (!value.empty() && value.front() == '\'')
        return true;

    if (value.empty())
        return true;

    try
    {
        size_t position = 0;
        stod(value, &position);
        return position == value.size();
    }
    catch (...)
    {
        return false;
    }
}

// Converts float array initializer expressions into valid Java float expressions.

static string convertFloatArrayValues(const string& values)
{
    string convertedValues;
    stringstream stream(values);
    string value;

    while (getline(stream, value, ','))
    {
        // Remove whitespace without calling the class member trim().
        size_t start = value.find_first_not_of(" \t\r\n");

        if (start == string::npos)
            value = "";
        else
        {
            size_t end = value.find_last_not_of(" \t\r\n");
            value = value.substr(start, end - start + 1);
        }

        if (!value.empty())
            value = "(float)(" + value + ")";

        if (!convertedValues.empty())
            convertedValues += ",";

        convertedValues += value;
    }

    return convertedValues;
}


string JavaTargetCodeGenerator::generate(
    const vector<string>& optimizedTAC)
{
    unordered_map<string, int> emptyTypes;
    return generate(optimizedTAC, emptyTypes);
}

string JavaTargetCodeGenerator::generate(
    const vector<string>& optimizedTAC,
    const unordered_map<string, int>& declaredTypes)
{
    stringstream output;

    unordered_map<string, int> labels;
    unordered_map<string, string> variableTypes;
    unordered_map<string, string> arrayTypes;
    unordered_set<string> variables;

    regex identifier("[A-Za-z_][A-Za-z0-9_]*");

    auto collectIdentifiers = [&](const string& expression)
    {
        string searchable = regex_replace(
            expression,
            regex("'([^'\\\\]|\\\\.)*'"),
            " "
        );

        for (
            sregex_iterator it(searchable.begin(), searchable.end(), identifier),
            end;
            it != end;
            ++it
        )
        {
            string name = it->str();

            if (name != "true" && name != "false" &&
                arrayTypes.find(name) == arrayTypes.end())
            {
                variables.insert(name);
            }
        }
    };

    for (const auto& entry : declaredTypes)
    {
        variableTypes[entry.first] = getJavaType(entry.second);
        variables.insert(entry.first);
    }

    // First pass: collect arrays, labels and scalar variables.
    for (int i = 0; i < (int)optimizedTAC.size(); i++)
    {
        string line = trim(optimizedTAC[i]);
        if (line.empty()) continue;

        if (line.back() == ':')
        {
            labels[line.substr(0, line.size() - 1)] = i;
            continue;
        }

        vector<string> fields = splitFields(line);

        if (fields[0] == "ARRAY_DECL" && fields.size() >= 3)
        {
            arrayTypes[fields[2]] = fields[1];
            continue;
        }

        if (fields[0] == "ARRAY_INIT" && fields.size() >= 3)
        {
            collectIdentifiers(fields[2]);
            continue;
        }

        if (fields[0] == "ARRAY_SET" && fields.size() >= 4)
        {
            collectIdentifiers(fields[2]);
            collectIdentifiers(fields[3]);
            continue;
        }

        if (fields[0] == "ARRAY_GET" && fields.size() >= 4)
        {
            variables.insert(fields[1]);
            collectIdentifiers(fields[3]);
            continue;
        }

        if (fields[0] == "ARRAY_LENGTH" && fields.size() >= 3)
        {
            variables.insert(fields[1]);
            continue;
        }

        if (line.rfind("GOTO ", 0) == 0)
            continue;

        if (line.rfind("IF_FALSE_GOTO ", 0) == 0)
        {
            string content = line.substr(14);
            size_t comma = content.find(',');

            if (comma != string::npos)
            {
                string condition = trim(content.substr(0, comma));
                variables.insert(condition);

                if (variableTypes.find(condition) == variableTypes.end())
                    variableTypes[condition] = "boolean";
            }

            continue;
        }

        if (line.rfind("PRINT ", 0) == 0)
        {
            string value = trim(line.substr(6));

            if (!isLiteral(value))
                collectIdentifiers(value);

            continue;
        }

        size_t equalPosition = line.find('=');

        if (equalPosition != string::npos)
        {
            string left = trim(line.substr(0, equalPosition));
            string right = trim(line.substr(equalPosition + 1));

            variables.insert(left);

            if (variableTypes.find(left) == variableTypes.end())
            {
                if (right == "true" || right == "false" ||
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

            collectIdentifiers(right);
        }
    }

    // Remove array names from scalar declarations.
    for (const auto& entry : arrayTypes)
        variables.erase(entry.first);

    output << "public class GeneratedProgram {\n";

    // Array declarations.
    for (const auto& entry : arrayTypes)
    {
        output << "    static " << entry.second << "[] "
               << entry.first << ";\n";
    }

    // Scalar variable declarations.
    for (const string& variable : variables)
    {
        string type = "double";

        if (variableTypes.find(variable) != variableTypes.end())
            type = variableTypes[variable];

        output << "    static " << type << " "
               << variable << ";\n";
    }

    output << "\n";
    output << "    public static void main(String[] args) {\n";
    output << "        int pc = 0;\n";
    output << "        while (pc >= 0 && pc < "
           << optimizedTAC.size() << ") {\n";
    output << "            switch (pc) {\n";

    // Second pass: generate Java instructions.
    for (int i = 0; i < (int)optimizedTAC.size(); i++)
    {
        string line = trim(optimizedTAC[i]);
        vector<string> fields = splitFields(line);

        output << "                case " << i << ": {\n";

        if (line.empty() || line.back() == ':')
        {
            output << "                    pc++;\n";
        }
        else if (fields[0] == "ARRAY_DECL")
        {
            output << "                    pc++;\n";
        }
        else if (fields[0] == "ARRAY_INIT" && fields.size() >= 3)
        {
            string name = fields[1];

            string type = arrayTypes.count(name)
                ? arrayTypes[name] : "int";

            string values = fields[2];

            if (type == "float")
                values = convertFloatArrayValues(values);

            output << "                    " << name
                   << " = new " << type << "[]{"
                   << values << "};\n";

            output << "                    pc++;\n";
        }
        else if (fields[0] == "ARRAY_SET" && fields.size() >= 4)
        {
            string name = fields[1];
            string index = fields[2];
            string value = fields[3];

            if (arrayTypes.count(name) &&
                arrayTypes[name] == "float")
            {
                value = "(float)(" + value + ")";
            }

            output << "                    " << name
                   << "[" << index << "] = "
                   << value << ";\n";

            output << "                    pc++;\n";
        }
        else if (fields[0] == "ARRAY_GET" && fields.size() >= 4)
        {
            output << "                    " << fields[1]
                   << " = " << fields[2]
                   << "[" << fields[3] << "];\n";

            output << "                    pc++;\n";
        }
        else if (fields[0] == "ARRAY_LENGTH" && fields.size() >= 3)
        {
            output << "                    " << fields[1]
                   << " = " << fields[2] << ".length;\n";

            output << "                    pc++;\n";
        }
        else if (line.rfind("GOTO ", 0) == 0)
        {
            string target = trim(line.substr(5));

            if (labels.count(target))
                output << "                    pc = " << labels[target] << ";\n";
            else
                output << "                    pc = -1;\n";
        }
        else if (line.rfind("IF_FALSE_GOTO ", 0) == 0)
        {
            string content = line.substr(14);
            size_t comma = content.find(',');

            if (comma != string::npos)
            {
                string condition = trim(content.substr(0, comma));
                string target = trim(content.substr(comma + 1));

                if (labels.count(target))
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
        else if (line.rfind("PRINT ", 0) == 0)
        {
            string value = trim(line.substr(6));

            output << "                    System.out.println("
                   << value << ");\n";

            output << "                    pc++;\n";
        }
        else
        {
            size_t equalPosition = line.find('=');

            if (equalPosition != string::npos)
            {
                string left = trim(line.substr(0, equalPosition));
                string right = trim(line.substr(equalPosition + 1));

                string type = variableTypes.count(left)
                    ? variableTypes[left] : "double";

                if (type == "int")
                {
                    output << "                    " << left
                           << " = (int)("
                           << javaExpression(right) << ");\n";
                }
                else if (type == "float")
                {
                    output << "                    " << left
                           << " = (float)("
                           << javaExpression(right) << ");\n";
                }
                else
                {
                    output << "                    " << left
                           << " = " << javaExpression(right) << ";\n";
                }
            }

            output << "                    pc++;\n";
        }

        output << "                    break;\n";
        output << "                }\n";
    }

    output << "                default:\n";
    output << "                    pc = -1;\n";
    output << "                    break;\n";
    output << "            }\n";
    output << "        }\n";
    output << "    }\n";
    output << "}\n";

    return output.str();
}

bool JavaTargetCodeGenerator::generateFile(
    const vector<string>& optimizedTAC,
    const string& outputFile)
{
    unordered_map<string, int> emptyTypes;
    return generateFile(optimizedTAC, emptyTypes, outputFile);
}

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