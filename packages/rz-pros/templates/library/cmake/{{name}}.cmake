# The library, which ships with this file. A team's project runs it again to compile the library.
find_package(v5-cmake REQUIRED)
find_package(rz-pros REQUIRED)

# Header-only? Leave out SOURCES and delete src/. Only the HEADERS files and folders ship: the recipe's check catches a
# header that a shipped one includes but that isn't listed, but not one nothing includes, such as an umbrella header
# next to include/{{name}}/. CXX_STANDARD is the oldest C++ standard the library needs, which programs using it then
# need too.
v5_library({{name}} SOURCES src/{{name}} HEADERS include/{{name}} CXX_STANDARD 20 PLATFORM pros::kernel)
