# A target of the project's own with the name of an installed library
add_library(greeter INTERFACE)
list(APPEND CMAKE_PREFIX_PATH "${CMAKE_CURRENT_SOURCE_DIR}/../../install")
find_package(greeter REQUIRED)
