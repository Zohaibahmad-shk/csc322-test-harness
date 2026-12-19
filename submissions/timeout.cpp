// timeout.cpp -- Sample submission D: a program that never finishes.
//
// The student accidentally wrote an endless loop after reading the
// input. The harness must kill it after the configured timeout (2 s)
// and mark every test TIMEOUT instead of hanging forever.
//
// Expected result: TIMEOUT on all 6 tests, 0/12 marks.
#include <iostream>

int main() {
    int t = 0;
    if (!(std::cin >> t)) return 0;
    long long x = 0, sum = 0;
    for (int i = 0; i < t && std::cin >> x; ++i) {
        sum += x;
    }
    // BUG: this loop never ends -- the program hangs after reading input.
    while (true) {
        sum += 1;
    }
    std::cout << sum << '\n';
    return 0;
}
