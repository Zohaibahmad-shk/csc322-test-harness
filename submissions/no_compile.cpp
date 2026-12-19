// no_compile.cpp -- Sample submission C: a program with a syntax error.
//
// The semicolon after "int t = 0" is missing, so g++ refuses to build
// it. The harness must report COMPILE_ERROR and award 0 marks.
//
// Expected result: COMPILE_ERROR, 0/12 marks.
#include <iostream>

int main() {
    int t = 0
    long long x = 0, sum = 0;
    for (int i = 0; i < t && std::cin >> x; ++i) {
        sum += x;
    }
    std::cout << sum << '\n';
    return 0;
}
