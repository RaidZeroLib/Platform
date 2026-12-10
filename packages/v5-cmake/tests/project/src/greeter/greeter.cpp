#include "greeter/greeter.hpp"
#include "punctuation/punctuation.hpp"

#include <v5/assets.hpp>

#include "detail.hpp"

// The library compiles with its own standard, C++20, where v5::asset works too
static_assert(__cplusplus == GREETER_STANDARD);
static_assert(greeter_detail == 1);

const char* greeting() { return GREETING EXCLAMATION; }

std::string_view signature() {
    auto asset = v5::asset<"greeter", "signature.txt">();
    return {reinterpret_cast<const char*>(asset.data()), asset.size()};
}
