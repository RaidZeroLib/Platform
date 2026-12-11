v5_library(mistake SOURCES src HEADERS include/mistake CXX_STANDARD 20)
target_link_libraries(mistake PUBLIC test::platform)
