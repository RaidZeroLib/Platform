#pragma once

// Needs C++23, but its library says C++20
#include <expected>

inline std::expected<int, int> understated() { return 1; }
