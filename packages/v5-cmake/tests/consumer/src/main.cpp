#include "Sign/stamp/stamp.hpp"
#include "greeter/greeter.hpp"
// Found through greeter, which links punctuation PUBLIC with LIBRARIES
#include "punctuation/punctuation.hpp"

static_assert(GREETER_STANDARD == 202002L);

// Uses what the test looks for in consumer.bin, so the linker keeps it
int main() { return greeting()[0] + signature()[0] + stamp()[0]; }
