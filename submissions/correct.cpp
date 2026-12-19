// correct.cpp -- Sample submission A: a fully correct solution.
//
// Assignment: the first integer T tells how many numbers follow; read the
// next T integers and print their sum.
//
// Expected result: passes all 6 tests (12/12 marks).
#include <iostream>

int main() {
    int t = 0;
    if (!(std::cin >> t)) return 0;  // no input at all: nothing to do
    long long x = 0, sum = 0;
    for (int i = 0; i < t && std::cin >> x; ++i) {
        sum += x;
    }
    std::cout << sum << '\n';
    return 0;
}
