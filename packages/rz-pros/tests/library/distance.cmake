# A library without a platform, which uses libm
find_package(v5-cmake REQUIRED)
v5_library(distance SOURCES src/distance HEADERS include/distance CXX_STANDARD 20)
