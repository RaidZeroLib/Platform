# Fine: an alias of a platform is that platform
add_library(alias::platform ALIAS test::platform)
v5_library(mistake SOURCES src HEADERS include/mistake CXX_STANDARD 20 PLATFORM alias::platform)
v5_program(robot SOURCES src/mistake.cpp PLATFORM test::platform LIBRARIES mistake)
