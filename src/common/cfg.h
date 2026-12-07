#ifndef CFG_H
#define CFG_H

#define MAX_BLOCKS 100
#define MAX_SUCCESSORS 10

typedef struct
{
    int id;
    int start;
    int end;

    int successors[MAX_SUCCESSORS];
    int successor_count;

} BasicBlock;

void init_cfg(void);
void add_basic_block(int start, int end);
void add_cfg_edge(int from, int to);
void build_cfg_from_tac(void);
void print_cfg(void);

#endif