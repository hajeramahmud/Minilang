#include <stdio.h>
#include <string.h>
#include "symbol_table.h"

static Symbol table[MAX_SYMBOLS];

static int count = 0;
static int current_scope = 0;
static int unique_counter = 0;

int semantic_error_count = 0;

void init_symbol_table()
{
    count = 0;
    current_scope = 0;
    unique_counter = 0;
    semantic_error_count = 0;
}

void enter_scope()
{
    if (current_scope < MAX_SCOPE - 1)
        current_scope++;
}

void exit_scope()
{
    int i;

    if (current_scope > 0)
    {
        for (i = count - 1; i >= 0; i--)
        {
            if (table[i].scope_level == current_scope)
            {
                int j;

                for (j = i; j < count - 1; j++)
                    table[j] = table[j + 1];

                count--;
            }
        }

        current_scope--;
    }
}

int lookup_symbol(const char *name)
{
    int i;

    for (i = count - 1; i >= 0; i--)
    {
        if (strcmp(table[i].name, name) == 0)
            return i;
    }

    return -1;
}

int insert_symbol(const char *name, const char *type)
{
    int i;

    if (strlen(name) >= MAX_NAME_LENGTH ||
        strlen(type) >= sizeof(table[0].type))
        return 0;

    if (count >= MAX_SYMBOLS)
        return 0;

    /* Duplicate check in current scope */

    for (i = count - 1; i >= 0; i--)
    {
        if (table[i].scope_level == current_scope &&
            strcmp(table[i].name, name) == 0)
            return 0;
    }

    strcpy(table[count].name, name);
    strcpy(table[count].type, type);

    table[count].scope_level = current_scope;

    /* Generate unique internal variable name */

    snprintf(
        table[count].unique_name,
        MAX_UNIQUE_NAME_LENGTH,
        "mlv_%s_%d",
        name,
        unique_counter++
    );

    count++;

    return 1;
}

const char *get_symbol_type(const char *name)
{
    int position = lookup_symbol(name);

    if (position == -1)
        return NULL;

    return table[position].type;
}

const char *get_symbol_unique_name(const char *name)
{
    int position = lookup_symbol(name);

    if (position == -1)
        return NULL;

    return table[position].unique_name;
}