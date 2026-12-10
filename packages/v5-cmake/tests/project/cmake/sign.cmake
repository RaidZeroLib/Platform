find_package(v5-cmake REQUIRED)
# A folder of sources, headers in a folder within one not named after the library, and an asset given as a file
v5_library(sign SOURCES src/Sign HEADERS include/Sign/stamp ASSETS static/stamp.txt CXX_STANDARD 23)
