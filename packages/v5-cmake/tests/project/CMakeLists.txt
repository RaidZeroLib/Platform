cmake_minimum_required(VERSION 4.0)
project(robot C CXX)
find_package(v5-cmake REQUIRED)
list(APPEND CMAKE_PREFIX_PATH "${CMAKE_CURRENT_SOURCE_DIR}/../platform")
find_package(test-platform REQUIRED)
include(cmake/punctuation.cmake)
include(greeter.cmake)
include(cmake/sign.cmake)
# The author's own checks, which teams' builds don't get
target_compile_options(greeter PRIVATE -Wall -Werror)
# Lower than the default, and no lower than its libraries need
v5_program(robot SOURCES src/main.cpp src/robot ASSETS static/greeting.txt CXX_STANDARD 23 PLATFORM test::platform
    LIBRARIES greeter sign)
