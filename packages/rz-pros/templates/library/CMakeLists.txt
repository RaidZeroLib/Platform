cmake_minimum_required(VERSION 4.0)
project({{name}} C CXX)

# Your warnings, for everything built here. Teams' builds don't get them, since this file doesn't ship.
add_compile_options(-Wall -Wextra -Werror)
include(cmake/{{name}}.cmake)

# A program to try the library with on V5, which doesn't ship with it
v5_program(example SOURCES example PLATFORM pros::kernel LIBRARIES {{name}})
