#include "Sign/stamp/stamp.hpp"

#include <v5/assets.hpp>

std::string_view stamp() {
    auto asset = v5::asset<"sign", "stamp.txt">();
    return {reinterpret_cast<const char*>(asset.data()), asset.size()};
}
