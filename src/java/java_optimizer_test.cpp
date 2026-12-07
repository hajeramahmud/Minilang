#include <iostream>
#include <vector>
#include <string>

#include "java_optimizer.h"

using namespace std;

int main()
{
    JavaTACOptimizer optimizer;

    vector<string> tac = {
        "t1 = 10 > 5",
        "IF_FALSE_GOTO t1, L1",
        "PRINT 100",
        "GOTO L2",
        "L1:",
        "PRINT 0",
        "L2:",

        "t2 = 10 < 5",
        "IF_FALSE_GOTO t2, L3",
        "PRINT 200",
        "L3:",

        "IF_FALSE_GOTO condition, L4",
        "PRINT 300",
        "L4:"
    };

    cout << "===== ORIGINAL TAC =====\n";

    for (const string& instruction : tac)
    {
        cout << instruction << endl;
    }

    optimizer.optimize(tac);

    optimizer.printOptimizedCode();

    cout << "\n===== BRANCH OPTIMIZATION TEST COMPLETED =====\n";

    return 0;
}