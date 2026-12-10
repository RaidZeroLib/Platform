find_package(v5-cmake REQUIRED)
v5_library(counter SOURCES src HEADERS include/counter ASSETS static CXX_STANDARD 20)
