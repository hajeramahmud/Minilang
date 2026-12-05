#ifndef TAC_H
#define TAC_H

#define MAX_TAC 500
#define MAX_OPERAND 50

typedef struct
{
    char result[MAX_OPERAND];
    char arg1[MAX_OPERAND];
    char op[10];
    char arg2[MAX_OPERAND];

} TAC;

void init_tac();

void add_tac(const char *result,
             const char *arg1,
             const char *op,
             const char *arg2);

void print_tac();

int get_tac_count();

TAC *get_tac_instruction(int index);

void remove_tac_instruction(int index);

#endif