#include <stdio.h>
#include <string.h>
#include "cfg.h"
#include "tac.h"

static BasicBlock blocks[MAX_BLOCKS];
static int block_count = 0;

void init_cfg(void)
{
    block_count = 0;
}

void add_basic_block(int start, int end)
{
    if (block_count >= MAX_BLOCKS)
    {
        printf("CFG Error: Maximum block limit exceeded\n");
        return;
    }

    blocks[block_count].id = block_count;
    blocks[block_count].start = start;
    blocks[block_count].end = end;
    blocks[block_count].successor_count = 0;

    block_count++;
}

void add_cfg_edge(int from, int to)
{
    int i;

    if (from < 0 || from >= block_count ||
        to < 0 || to >= block_count)
        return;

    if (blocks[from].successor_count >= MAX_SUCCESSORS)
        return;

    for (i = 0; i < blocks[from].successor_count; i++)
    {
        if (blocks[from].successors[i] == to)
            return;
    }

    blocks[from].successors[
        blocks[from].successor_count
    ] = to;

    blocks[from].successor_count++;
}

static int find_label_block(const char *label)
{
    int i;
    TAC *instruction;

    for (i = 0; i < block_count; i++)
    {
        instruction = get_tac_instruction(blocks[i].start);

        if (instruction != NULL &&
            strcmp(instruction->result, "label") == 0 &&
            strcmp(instruction->arg1, label) == 0)
            return i;
    }

    return -1;
}

void build_cfg_from_tac(void)
{
    int leaders[MAX_TAC] = {0};
    int count;
    int i, j;
    int start;
    int last;
    int target;
    TAC *instruction;

    init_cfg();

    count = get_tac_count();

    if (count == 0)
        return;

    leaders[0] = 1;

    for (i = 0; i < count; i++)
    {
        instruction = get_tac_instruction(i);

        if (instruction == NULL)
            continue;

        if (strcmp(instruction->result, "label") == 0)
            leaders[i] = 1;

        if (strcmp(instruction->result, "goto") == 0 ||
            strcmp(instruction->result, "ifFalse") == 0)
        {
            if (i + 1 < count)
                leaders[i + 1] = 1;
        }
    }

    start = 0;

    for (i = 1; i <= count; i++)
    {
        if (i == count || leaders[i])
        {
            add_basic_block(start, i - 1);
            start = i;
        }
    }

    for (i = 0; i < block_count; i++)
    {
        last = blocks[i].end;
        instruction = get_tac_instruction(last);

        if (instruction == NULL)
            continue;

        if (strcmp(instruction->result, "goto") == 0)
        {
            target = find_label_block(instruction->arg1);

            if (target != -1)
                add_cfg_edge(i, target);
        }
        else if (strcmp(instruction->result, "ifFalse") == 0)
        {
            target = find_label_block(instruction->arg2);

            if (target != -1)
                add_cfg_edge(i, target);

            if (i + 1 < block_count)
                add_cfg_edge(i, i + 1);
        }
        else
        {
            if (i + 1 < block_count)
                add_cfg_edge(i, i + 1);
        }
    }
}

void print_cfg(void)
{
    int i, j;

    printf("\nControl Flow Graph:\n");

    for (i = 0; i < block_count; i++)
    {
        printf("Block %d: TAC[%d - %d]\n",
               blocks[i].id,
               blocks[i].start,
               blocks[i].end);

        printf("  Successors: ");

        if (blocks[i].successor_count == 0)
            printf("None");

        for (j = 0; j < blocks[i].successor_count; j++)
        {
            printf("B%d", blocks[i].successors[j]);

            if (j < blocks[i].successor_count - 1)
                printf(", ");
        }

        printf("\n");
    }
}