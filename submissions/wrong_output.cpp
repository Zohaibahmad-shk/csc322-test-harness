// wrong_output.cpp -- Sample submission B: a program with a logic error.
//
// The student reads T and the T numbers correctly, but adds up all but
// the last one (an off-by-one error in the loop). The program compiles
// and runs fine, so this is a pure output bug.
//
// Expected result: passes only t4 (T = 0, so "all but the last" is an
// empty sum = 0) -- 1/6 tests, 2/12 marks.
#include <iostream>
#include <vector>

int main() {
    int t = 0;
    if (!(std::cin >> t)) return 0;
    std::vector<long long> nums;
    long long x = 0;
    for (int i = 0; i < t && std::cin >> x; ++i) {
        nums.push_back(x);
    }
    long long sum = 0;
    for (std::size_t i = 0; i + 1 < nums.size(); ++i) {  // BUG: skips last
        sum += nums[i];
    }
    std::cout << sum << '\n';
    return 0;
}
