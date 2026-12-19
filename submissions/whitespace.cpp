// whitespace.cpp -- Sample submission F: correct logic, sloppy output.
//
// The sum is right, but the program prints a leading space and a trailing
// space around it. The exact diff against the expected output therefore
// fails, while a whitespace-insensitive diff passes. The harness reports
// this as WHITESPACE_DIFF so the teacher can see the logic was correct
// and decide how to mark it.
//
// Expected result: WHITESPACE_DIFF on all 6 tests, 0/12 marks (exact
// match is required for marks), with the reason recorded in the report.
#include <iostream>

int main() {
    int t = 0;
    if (!(std::cin >> t)) return 0;
    long long x = 0, sum = 0;
    for (int i = 0; i < t && std::cin >> x; ++i) {
        sum += x;
    }
    std::cout << ' ' << sum << ' ' << '\n';  // BUG: extra spaces
    return 0;
}
