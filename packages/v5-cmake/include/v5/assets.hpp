#pragma once

// Reads the files that ASSETS links into a program or library:
//
//   auto logo = v5::asset<"logo.png">();          // one of the program's
//   auto icon = v5::asset<"lemlib", "icon.png">(); // one of a library's
//
// A file is named by its path in the ASSETS folder, or its name when ASSETS names the file. v5-cmake generates each
// asset's definition, so a name that isn't an asset fails to link, as an undefined reference to v5::asset<…>().

#include <cstddef>
#include <span>

namespace v5 {

// A name given as a template argument
template <std::size_t size> struct name {
    char text[size];

    consteval name(const char (&value)[size]) {
        for (std::size_t i = 0; i < size; ++i) {
            text[i] = value[i];
        }
    }
};

template <name file> std::span<const std::byte> asset();

template <name library, name file> std::span<const std::byte> asset();

} // namespace v5
