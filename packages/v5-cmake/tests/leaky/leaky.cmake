find_package(v5-cmake REQUIRED)
v5_library(leaky HEADERS include/leaky CXX_STANDARD 20 LIBRARIES dependency::dependency)
