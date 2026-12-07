#ifndef JAVA_CODEGEN_BRIDGE_H
#define JAVA_CODEGEN_BRIDGE_H

#ifdef __cplusplus
extern "C" {
#endif

void tacReset(void);

void tacDeclareVariable(
    const char *variable,
    int type
);

char *tacArithmeticTyped(
    const char *left,
    const char *operation,
    const char *right,
    int resultType
);

char *tacComparison(
    const char *left,
    const char *operation,
    const char *right
);

char *tacArithmetic(
    const char *left,
    const char *operation,
    const char *right
);

void tacAssignment(
    const char *variable,
    const char *value
);

void tacPrintValue(const char *value);

char *tacNewLabel(void);

void tacGenerateLabel(const char *label);
void tacGenerateGoto(const char *label);

void tacGenerateIfFalseGoto(
    const char *condition,
    const char *label
);

void tacDisplay(void);
void tacOptimizeDisplay(void);

#ifdef __cplusplus
}
#endif

#endif