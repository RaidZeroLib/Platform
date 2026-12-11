include(helpers/newer.cmake)
v5_program(robot SOURCES src/mistake.cpp CXX_STANDARD 20 PLATFORM test::platform LIBRARIES newer)
