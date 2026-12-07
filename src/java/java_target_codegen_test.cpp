
#include <iostream>
#include <vector>
#include <string>

#include "java_target_codegen.h"

using namespace std;

int main()
{
    JavaTargetCodeGenerator generator;

    vector<string> optimizedTAC = {
        "x = 14",
        "t1 = x > 10",
        "IF_FALSE_GOTO t1, L1",
        "PRINT x",
        "GOTO L2",
        "L1:",
        "PRINT 0",
        "L2:"
    };

    cout << "===== IF ELSE TAC =====\n";

    for (const string& instruction : optimizedTAC)
    {
        cout << instruction << endl;
    }

    cout << "\n===== GENERATED JAVA CODE =====\n";

    string javaCode = generator.generate(optimizedTAC);

    cout << javaCode;

    if (!generator.generateFile(
        optimizedTAC,
        "output/GeneratedProgram.java"))
    {
        cout << "\nJava file generation failed!\n";
        return 1;
    }

    cout << "\nJava source file generated successfully!\n";

    return 0;
}
