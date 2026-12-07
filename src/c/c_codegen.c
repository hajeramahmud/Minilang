#include <stdio.h>
#include <string.h>
#include <ctype.h>

#include "../common/tac.h"
#include "c_codegen.h"

#define MAX_CODEGEN_VARS 200
#define MAX_VAR_LENGTH 50

static char variables[MAX_CODEGEN_VARS][MAX_VAR_LENGTH];
static int variable_count = 0;

/* Check whether a token is a C identifier */

static int is_identifier(const char *text)
{
    int i;

    if (text == NULL || text[0] == '\0')
        return 0;

    if (!isalpha((unsigned char)text[0]) &&
        text[0] != '_')
        return 0;

    for (i = 1; text[i] != '\0'; i++)
    {
        if (!isalnum((unsigned char)text[i]) &&
            text[i] != '_')
            return 0;
    }

    return 1;
}

/* Add variable if it does not already exist */

static void add_variable(const char *name)
{
    int i;

    if (!is_identifier(name))
        return;

    for (i = 0; i < variable_count; i++)
    {
        if (strcmp(variables[i], name) == 0)
            return;
    }

    if (variable_count >= MAX_CODEGEN_VARS)
        return;

    snprintf(variables[variable_count],
             MAX_VAR_LENGTH, "%s", name);

    variable_count++;
}

/* Collect variables from TAC */

static void collect_variables(void)
{
    int i;
    TAC *instruction;

    variable_count = 0;

    for (i = 0; i < get_tac_count(); i++)
    {
        instruction = get_tac_instruction(i);

        if (instruction == NULL)
            continue;

        if (strcmp(instruction->result, "label") == 0 ||
            strcmp(instruction->result, "goto") == 0)
            continue;

        if (strcmp(instruction->result, "ifFalse") == 0)
        {
            add_variable(instruction->arg1);
            continue;
        }

        if (strcmp(instruction->result, "print") == 0)
        {
            add_variable(instruction->arg1);
            continue;
        }

        add_variable(instruction->result);
        add_variable(instruction->arg1);
        add_variable(instruction->arg2);
    }
}

/* Generate C source code from TAC */

int generate_c_code(const char *filename)
{
    FILE *file;
    int i;
    TAC *instruction;

    if (filename == NULL)
        return 0;

    file = fopen(filename, "w");

    if (file == NULL)
    {
        printf("Code Generation Error: Cannot create file\n");
        return 0;
    }

    collect_variables();

    fprintf(file, "#include <stdio.h>\n\n");
    fprintf(file, "int main(void)\n");
    fprintf(file, "{\n");

    /* Declare variables and temporary variables */

    for (i = 0; i < variable_count; i++)
    {
        fprintf(file, "    double %s = 0.0;\n",
                variables[i]);
    }

    fprintf(file, "\n");

    /* Generate statements */

    for (i = 0; i < get_tac_count(); i++)
    {
        instruction = get_tac_instruction(i);

        if (instruction == NULL)
            continue;

        /* Label */

        if (strcmp(instruction->result, "label") == 0)
        {
            fprintf(file, "%s:\n", instruction->arg1);
        }

        /* Unconditional jump */

        else if (strcmp(instruction->result, "goto") == 0)
        {
            fprintf(file, "    goto %s;\n",
                    instruction->arg1);
        }

        /* Conditional jump */

        else if (strcmp(instruction->result, "ifFalse") == 0)
        {
            fprintf(file, "    if (!(%s)) goto %s;\n",
                    instruction->arg1,
                    instruction->arg2);
        }

        /* Print */

        else if (strcmp(instruction->result, "print") == 0)
        {
            fprintf(file,
                    "    printf(\"%%.15g\\n\", (double)(%s));\n",
                    instruction->arg1);
        }

        /* Assignment */

        else if (instruction->op[0] == '\0')
        {
            fprintf(file, "    %s = %s;\n",
                    instruction->result,
                    instruction->arg1);
        }

        /* Arithmetic and relational operations */

        else if (strcmp(instruction->op, "%") == 0)
        {
            fprintf(file,
                    "    %s = (double)((long)(%s) %% (long)(%s));\n",
                    instruction->result,
                    instruction->arg1,
                    instruction->arg2);
        }

        else
        {
            fprintf(file, "    %s = %s %s %s;\n",
                    instruction->result,
                    instruction->arg1,
                    instruction->op,
                    instruction->arg2);
        }
    }

    fprintf(file, "\n    return 0;\n");
    fprintf(file, "}\n");

    fclose(file);

    printf("\nC Code Generation: Successful!\n");
    printf("Generated file: %s\n", filename);

    return 1;
}