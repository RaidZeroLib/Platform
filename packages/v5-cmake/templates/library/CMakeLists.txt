cmake_minimum_required(VERSION 4.0)
project({{name}} C CXX)

# Your warnings, for everything built here. Teams' builds don't get them, since this file doesn't ship.
add_compile_options(-Wall -Wextra -Werror)
include(cmake/{{name}}.cmake)

# The tests, built by the test preset. Packaging builds only the library.
if(RZ_BUILD STREQUAL "test")
    find_package(GTest REQUIRED)
    v5_test({{name}}-test SOURCES test LIBRARIES {{name}} GTest::gtest_main)
endif()
