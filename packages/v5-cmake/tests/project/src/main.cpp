#include "Sign/stamp/stamp.hpp"
#include "greeter/greeter.hpp"

#include <v5/assets.hpp>

// Uses what the test looks for in robot.bin, so the linker keeps it
int main() {
    auto greeting_asset = v5::asset<"greeting.txt">();
    return greeting()[0] + stamp()[0] + static_cast<int>(greeting_asset[0]) + static_cast<int>(greeting_asset.size());
}
