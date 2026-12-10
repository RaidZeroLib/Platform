# leaky.cmake links dependency without finding it, which works here only because this file included it first.
# unbuilt includes a header from a folder that doesn't ship, and understated's header needs a newer standard than it says.
cmake_minimum_required(VERSION 4.0)
project(leaky C CXX)
find_package(v5-cmake REQUIRED)
include(dependency.cmake)
include(leaky.cmake)
include(unbuilt.cmake)
include(understated.cmake)
