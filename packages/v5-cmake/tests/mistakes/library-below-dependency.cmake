# Links a library that needs C++23, so CMake would raise mistake to it silently
include(helpers/newer.cmake)
v5_library(mistake SOURCES src HEADERS include/mistake CXX_STANDARD 20 LIBRARIES newer)
