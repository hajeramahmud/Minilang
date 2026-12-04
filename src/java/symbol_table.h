
#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#include <iostream>
#include <map>
#include <string>

using namespace std;

class SymbolTable {
private:
    map<string, string> symbols;

public:
    bool declareVariable(string name, string type) {
        if (symbols.find(name) != symbols.end()) {
            cerr << "Semantic Error: Variable '"
                 << name << "' already declared." << endl;
            return false;
        }

        symbols[name] = type;
        return true;
    }

    bool isDeclared(string name) {
        return symbols.find(name) != symbols.end();
    }

    string getType(string name) {
        if (isDeclared(name)) {
            return symbols[name];
        }

        return "";
    }
};

#endif
