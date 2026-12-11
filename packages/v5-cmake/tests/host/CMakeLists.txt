# A library built with the host's compiler, and its test, which runs on the host
cmake_minimum_required(VERSION 4.0)
project(host C CXX)
find_package(v5-cmake REQUIRED)
include(counter.cmake)
v5_test(counter-test SOURCES test LIBRARIES counter)
