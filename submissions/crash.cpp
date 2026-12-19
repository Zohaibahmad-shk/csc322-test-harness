// crash.cpp -- Sample submission E: a program that crashes at run time.
//
// The student dereferences a null pointer, so the program is killed by
// SIGSEGV (exit code 139) before printing anything. The harness must
// record RUNTIME_ERROR, not treat the empty output as a normal failure.
//
// Expected result: RUNTIME_ERROR on all 6 tests, 0/12 marks.
#include <iostream>

int main() {
    int t = 0;
    if (!(std::cin >> t)) return 0;
    long long x = 0, sum = 0;
    for (int i = 0; i < t && std::cin >> x; ++i) {
        sum += x;
    }
    int *p = nullptr;
    *p = 42;  // BUG: null pointer dereference -> segmentation fault
    std::cout << sum << '\n';
    return 0;
}
