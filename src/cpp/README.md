
# Mini C++ Compiler

## Overview

This project implements a simplified C++ compiler using Flex and Bison.

It demonstrates six major phases of compiler construction, from lexical analysis to target-code generation.

## Technologies

- C++
- Flex
- Bison
- Three-Address Code (TAC)
- Constant Folding Optimization

## Compiler Phases

### Phase 1: Lexical Analysis
Recognizes keywords, identifiers, numbers, operators, and symbols using Flex.

### Phase 2: Syntax Analysis
Checks whether source programs follow the defined grammar using Bison.

### Phase 3: Semantic Analysis
Checks variable declarations, duplicate declarations, undeclared variables, and basic type compatibility.

### Phase 4: Intermediate Code Generation
Generates Three-Address Code (TAC) for expressions and statements.

### Phase 5: Code Optimization
Uses constant folding to evaluate arithmetic expressions containing only constants.

### Phase 6: Target-Code Generation
Translates intermediate code into C++ source code.

## Supported Language Features

- Integer and floating-point variables
- Variable declarations
- Variable initialization
- Assignment statements
- Addition, subtraction, multiplication, and division
- Parentheses
- Unary minus
- Print statements
- Single-line comments in input programs

## Example

```cpp
int a = 10;
int b = 20;
int result;

result = a + b;
print(result);
```

## Limitations

This is a simplified educational compiler, not a complete implementation of C++.

It does not currently support classes, functions, arrays, pointers, loops, or conditional statements.

## Project Structure

- `cpp_compiler.hpp`: Compiler data structures and declarations
- `cpp_compiler.cpp`: Core compiler functions
- `cpp_lexer.l`: Flex lexical analyzer
- `cpp_parser.y`: Bison syntax analyzer
- `main.cpp`: Main compiler driver

## How to Build and Run

Run these commands from the `src/cpp` directory.

1. Generate the parser:
   `bison -d -o cpp_parser.tab.cpp cpp_parser.y`

2. Generate the lexer:
   `flex -o cpp_lexer.yy.cpp cpp_lexer.l`

3. Compile:
   `g++ -std=c++17 main.cpp cpp_compiler.cpp cpp_parser.tab.cpp cpp_lexer.yy.cpp -o cpp_compiler`

4. Run the example:
   `./cpp_compiler ../../examples/cpp/basic.cpp`
- `cpp_parser.y`: Bison syntax analyzer
- `main.cpp`: Main compiler driver
