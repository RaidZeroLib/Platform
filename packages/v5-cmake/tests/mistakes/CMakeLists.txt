# Each <mistake>.cmake here would break its library in a team's project, so configuring with -DMISTAKE=<mistake> stops.
cmake_minimum_required(VERSION 4.0)
project(mistakes C CXX)
find_package(v5-cmake REQUIRED)
list(APPEND CMAKE_PREFIX_PATH "${CMAKE_CURRENT_SOURCE_DIR}/../platform")
find_package(test-platform REQUIRED)
include(${MISTAKE}.cmake)
