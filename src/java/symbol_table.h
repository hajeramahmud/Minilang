
#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#include <string.h>

#define MAX_SYMBOLS 100
#define MAX_NAME_LENGTH 100

typedef enum {
    TYPE_INT,
    TYPE_FLOAT,
    TYPE_CHAR,
    TYPE_BOOLEAN,
    TYPE_ERROR
} DataType;

typedef struct {
    char names[MAX_SYMBOLS][MAX_NAME_LENGTH];
    DataType types[MAX_SYMBOLS];
    int count;
} SymbolTable;

static inline void initSymbolTable(SymbolTable *table)
{
    table->count = 0;
}

static inline int declareSymbol(
    SymbolTable *table,
    const char *name,
    DataType type)
{
    for (int i = 0; i < table->count; i++)
    {
        if (strcmp(table->names[i], name) == 0)
            return 0;
    }

    if (table->count >= MAX_SYMBOLS ||
        strlen(name) >= MAX_NAME_LENGTH)
        return 0;

    strcpy(table->names[table->count], name);
    table->types[table->count] = type;
    table->count++;

    return 1;
}

static inline int isSymbolDeclared(
    const SymbolTable *table,
    const char *name)
{
    for (int i = 0; i < table->count; i++)
    {
        if (strcmp(table->names[i], name) == 0)
            return 1;
    }

    return 0;
}

static inline DataType getSymbolType(
    const SymbolTable *table,
    const char *name)
{
    for (int i = 0; i < table->count; i++)
    {
        if (strcmp(table->names[i], name) == 0)
            return table->types[i];
    }

    return TYPE_ERROR;
}

#endif