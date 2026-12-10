add_library(other::platform INTERFACE IMPORTED)
v5_platform(other::platform)
v5_library(mistake SOURCES src HEADERS include/mistake CXX_STANDARD 20 PLATFORM other::platform)
v5_program(robot SOURCES src/mistake.cpp PLATFORM test::platform LIBRARIES mistake)
