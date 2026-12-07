#include <stdio.h>
#include <string.h>
#include "tac.h"

static TAC instructions[MAX_TAC];
static int tac_count = 0;

void init_tac()
{
    tac_count = 0;
}

void add_tac(const char *result,
             const char *arg1,
             const char *op,
             const char *arg2)
{
    if (tac_count >= MAX_TAC)
    {
        printf("TAC Error: Instruction limit exceeded\n");
        return;
    }

    snprintf(instructions[tac_count].result,
             MAX_OPERAND, "%s", result);

    snprintf(instructions[tac_count].arg1,
             MAX_OPERAND, "%s", arg1);

    snprintf(instructions[tac_count].op,
             sizeof(instructions[tac_count].op), "%s", op);

    snprintf(instructions[tac_count].arg2,
             MAX_OPERAND, "%s", arg2);

    tac_count++;
}

void print_tac()
{
    int i;

    printf("\nThree Address Code:\n");

    for (i = 0; i < tac_count; i++)
    {
        if (strcmp(instructions[i].result, "label") == 0)
        {
            printf("%s:\n", instructions[i].arg1);
        }
        else if (strcmp(instructions[i].result, "goto") == 0)
        {
            printf("goto %s\n", instructions[i].arg1);
        }
        else if (strcmp(instructions[i].result, "ifFalse") == 0)
        {
            printf("ifFalse %s goto %s\n",
                   instructions[i].arg1,
                   instructions[i].arg2);
        }
        else if (instructions[i].op[0] == '\0')
        {
            if (strcmp(instructions[i].result, "print") == 0)
            {
                printf("print %s\n",
                       instructions[i].arg1);
            }
            else
            {
                printf("%s = %s\n",
                       instructions[i].result,
                       instructions[i].arg1);
            }
        }
        else
        {
            printf("%s = %s %s %s\n",
                   instructions[i].result,
                   instructions[i].arg1,
                   instructions[i].op,
                   instructions[i].arg2);
        }
    }
}

int get_tac_count()
{
    return tac_count;
}

TAC *get_tac_instruction(int index)
{
    if (index < 0 || index >= tac_count)
        return NULL;

    return &instructions[index];
}

void remove_tac_instruction(int index)
{
    int i;

    if (index < 0 || index >= tac_count)
        return;

    for (i = index; i < tac_count - 1; i++)
    {
        instructions[i] = instructions[i + 1];
    }

    tac_count--;
}