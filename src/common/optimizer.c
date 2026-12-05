#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "optimizer.h"

#define MAX_CONSTANTS 500

typedef struct
{
    char name[MAX_OPERAND];
    char value[MAX_OPERAND];
    int active;
} Constant;

static Constant constants[MAX_CONSTANTS];

/* CONSTANT PROPAGATION */

static void clear_constants(void)
{
    int i;

    for (i = 0; i < MAX_CONSTANTS; i++)
        constants[i].active = 0;
}

static int is_number(const char *text)
{
    char *end;

    strtol(text, &end, 10);

    return text[0] != '\0' && *end == '\0';
}

static int find_constant(const char *name)
{
    int i;

    for (i = 0; i < MAX_CONSTANTS; i++)
    {
        if (constants[i].active &&
            strcmp(constants[i].name, name) == 0)
            return i;
    }

    return -1;
}

static void set_constant(const char *name, const char *value)
{
    int i = find_constant(name);

    if (i == -1)
    {
        for (i = 0; i < MAX_CONSTANTS; i++)
        {
            if (!constants[i].active)
                break;
        }
    }

    if (i >= MAX_CONSTANTS)
        return;

    snprintf(constants[i].name, MAX_OPERAND, "%s", name);
    snprintf(constants[i].value, MAX_OPERAND, "%s", value);
    constants[i].active = 1;
}

static void replace_constant(char *operand)
{
    int i = find_constant(operand);

    if (i != -1)
    {
        snprintf(operand, MAX_OPERAND, "%s",
                 constants[i].value);
    }
}

/* CONSTANT FOLDING */

static void fold_instruction(TAC *instruction)
{
    long left, right, result;
    char *end1, *end2;
    char value[MAX_OPERAND];

    if (instruction->op[0] == '\0')
        return;

    if (!is_number(instruction->arg1) ||
        !is_number(instruction->arg2))
        return;

    left = strtol(instruction->arg1, &end1, 10);
    right = strtol(instruction->arg2, &end2, 10);

    if (*end1 != '\0' || *end2 != '\0')
        return;

    if (strcmp(instruction->op, "+") == 0)
        result = left + right;
    else if (strcmp(instruction->op, "-") == 0)
        result = left - right;
    else if (strcmp(instruction->op, "*") == 0)
        result = left * right;
    else if (strcmp(instruction->op, "/") == 0)
    {
        if (right == 0)
            return;

        result = left / right;
    }
    else if (strcmp(instruction->op, "%") == 0)
    {
        if (right == 0)
            return;

        result = left % right;
    }
    else
        return;

    snprintf(value, sizeof(value), "%ld", result);

    snprintf(instruction->arg1, MAX_OPERAND, "%s", value);

    instruction->op[0] = '\0';
    instruction->arg2[0] = '\0';
}

/* DEAD CODE ELIMINATION */

static int is_temporary(const char *name)
{
    int i;

    if (name[0] != 't' || name[1] == '\0')
        return 0;

    for (i = 1; name[i] != '\0'; i++)
    {
        if (name[i] < '0' || name[i] > '9')
            return 0;
    }

    return 1;
}

static int is_temporary_used(const char *name)
{
    int i;
    TAC *instruction;

    for (i = 0; i < get_tac_count(); i++)
    {
        instruction = get_tac_instruction(i);

        if (instruction == NULL)
            continue;

        if (strcmp(instruction->arg1, name) == 0 ||
            strcmp(instruction->arg2, name) == 0)
            return 1;
    }

    return 0;
}

static void eliminate_dead_code(void)
{
    int i;
    int changed = 1;
    TAC *instruction;

    while (changed)
    {
        changed = 0;

        for (i = get_tac_count() - 1; i >= 0; i--)
        {
            instruction = get_tac_instruction(i);

            if (instruction == NULL)
                continue;

            if (is_temporary(instruction->result) &&
                !is_temporary_used(instruction->result))
            {
                remove_tac_instruction(i);
                changed = 1;
            }
        }
    }
}

/* MAIN OPTIMIZER */

void optimize_tac(void)
{
    int i;
    TAC *instruction;

    clear_constants();

    for (i = 0; i < get_tac_count(); i++)
    {
        instruction = get_tac_instruction(i);

        if (instruction == NULL)
            continue;

        if (strcmp(instruction->result, "label") == 0 ||
            strcmp(instruction->result, "goto") == 0 ||
            strcmp(instruction->result, "ifFalse") == 0)
        {
            clear_constants();
            continue;
        }

        replace_constant(instruction->arg1);

        if (instruction->op[0] != '\0')
            replace_constant(instruction->arg2);

        fold_instruction(instruction);

        if (strcmp(instruction->result, "print") == 0)
            continue;

        if (instruction->op[0] == '\0')
        {
            if (is_number(instruction->arg1))
            {
                set_constant(instruction->result,
                             instruction->arg1);
            }
            else
            {
                int old = find_constant(instruction->result);

                if (old != -1)
                    constants[old].active = 0;
            }
        }
    }

    eliminate_dead_code();
}