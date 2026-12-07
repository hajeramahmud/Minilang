#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#define MAX_SYMBOLS 100
#define MAX_NAME_LENGTH 50
#define MAX_SCOPE 50
#define MAX_UNIQUE_NAME_LENGTH 80

typedef struct {
    char name[MAX_NAME_LENGTH];
    char type[20];
    char unique_name[MAX_UNIQUE_NAME_LENGTH];
    int scope_level;
} Symbol;

void init_symbol_table();

int insert_symbol(const char *name, const char *type);

int lookup_symbol(const char *name);

const char *get_symbol_type(const char *name);

const char *get_symbol_unique_name(const char *name);

void enter_scope();
void exit_scope();

extern int semantic_error_count;

#endif