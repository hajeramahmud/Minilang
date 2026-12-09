
#include "cpp_compiler.hpp"

#include <iostream>
#include <cstdio>
#include <string>

int yyparse(void);

int main(int argc, char* argv[])
{
    std::cout << "=================================\n";
    std::cout << "       Mini C++ Compiler\n";
    std::cout << "=================================\n\n";

    
    if (argc < 2) {
        std::cerr << "Usage: cpp_compiler <source_file>\n";
        return 1;
    }

    yyin = std::fopen(argv[1], "r");

    if (yyin == nullptr) {
        std::cerr << "Error: Cannot open input file: "
                  << argv[1] << "\n";
        return 1;
    }

    std::cout << "Input file: " << argv[1] << "\n\n";

    
    std::cout << "Phase 1: Lexical Analysis\n";
    std::cout << "Phase 2: Syntax Analysis\n";

    int parseResult = yyparse();

    std::fclose(yyin);

    if (parseResult != 0 || compiler.syntaxErrors > 0) {
        std::cerr << "\nCompilation failed: Syntax errors found.\n";
        return 1;
    }

    std::cout << "Syntax analysis passed!\n\n";

    
    std::cout << "Phase 3: Semantic Analysis\n";

    if (compiler.semanticErrors > 0) {
        std::cerr << "Compilation failed: "
                  << compiler.semanticErrors
                  << " semantic error(s) found.\n";
        return 1;
    }

    std::cout << "Semantic analysis passed!\n\n";

    
    std::cout << "Phase 4: Intermediate Code Generation\n";

    compiler.printTAC();

    
    std::cout << "\nPhase 5: Code Optimization\n";

    compiler.optimize();

    if (compiler.semanticErrors > 0) {
        std::cerr << "Compilation failed during optimization.\n";
        return 1;
    }

    compiler.printTAC();

    
    std::cout << "\nPhase 6: Target Code Generation\n";

    compiler.generateTargetCode("generated_cpp.cpp");

    std::cout << "\n=================================\n";
    std::cout << "Compilation completed successfully!\n";
    std::cout << "Generated file: generated_cpp.cpp\n";
    std::cout << "=================================\n";

    return 0;
}
