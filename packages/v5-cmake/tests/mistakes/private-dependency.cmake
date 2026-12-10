# Fine: a static library that uses C++23 privately asks nothing of what links it
include(helpers/newer.cmake)
add_library(wrapper STATIC src/mistake.cpp)
target_link_libraries(wrapper PRIVATE newer)
v5_program(robot SOURCES src/mistake.cpp CXX_STANDARD 20 PLATFORM test::platform LIBRARIES wrapper)
