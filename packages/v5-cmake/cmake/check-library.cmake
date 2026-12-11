# Checks that each library installed in PREFIX builds in a project of its own, as in a team's: its file finds everything
# it uses, its sources compile, and each header it ships compiles on its own, with the oldest C++ standard the library
# says it needs. A library's recipe runs it as its test:
#
#   cmake -DPREFIX="$PREFIX" -P "$PREFIX/share/v5-cmake/check-library.cmake"
#
# It builds for V5, and with HOST=ON also with the host's compiler, for libraries that build there. LIBRARIES limits it
# to the libraries a package ships, such as -DLIBRARIES="mylib;mylib-pros", rather than also checking its dependencies.
cmake_minimum_required(VERSION 4.0)

if(NOT PREFIX)
    message(FATAL_ERROR "check-library.cmake needs -DPREFIX=<the prefix the libraries are installed in>.")
endif()
cmake_path(ABSOLUTE_PATH PREFIX NORMALIZE)

# The libraries are the packages v5_library installed: a config, and the folder of what it compiles
file(GLOB configs "${PREFIX}/share/cmake/*/*Config.cmake")
set(libraries "")
foreach(config IN LISTS configs)
    cmake_path(GET config PARENT_PATH directory)
    cmake_path(GET directory FILENAME name)
    if(EXISTS "${PREFIX}/share/${name}/CMakeLists.txt")
        list(APPEND libraries ${name})
    endif()
endforeach()
if(NOT libraries)
    message(FATAL_ERROR "check-library.cmake found no libraries from v5_library in ${PREFIX}.")
endif()
if(LIBRARIES)
    foreach(library IN LISTS LIBRARIES)
        if(NOT library IN_LIST libraries)
            message(FATAL_ERROR "check-library.cmake found no library ${library} from v5_library in ${PREFIX}.")
        endif()
    endforeach()
    set(libraries ${LIBRARIES})
endif()

set(targets V5)
if(HOST)
    list(APPEND targets host)
endif()

# One project per library, so a dependency another library finds can't hide one this library's file doesn't
foreach(library IN LISTS libraries)
    set(project "${CMAKE_CURRENT_BINARY_DIR}/v5-check/${library}")
    file(WRITE "${project}/CMakeLists.txt" [[
cmake_minimum_required(VERSION 4.0)
project(check C CXX)
set(CMAKE_CXX_SCAN_FOR_MODULES OFF)
find_package(${LIBRARY} REQUIRED)
cmake_path(IS_PREFIX V5_CHECK_PREFIX "${${LIBRARY}_DIR}" NORMALIZE inside)
if(NOT inside)
    message(FATAL_ERROR "find_package(${LIBRARY}) found ${${LIBRARY}_DIR}, which isn't in ${V5_CHECK_PREFIX}.")
endif()

set(sources "${CMAKE_CURRENT_BINARY_DIR}/empty.cpp")
file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/empty.cpp" "")
get_target_property(headers ${LIBRARY} V5_LIBRARY_HEADERS)
foreach(header IN LISTS headers)
    # Not .inc or .ipp, which ship too: they're pieces of another header, included partway through it
    if(header MATCHES "\\.(h|hh|hpp|hxx|h\\+\\+)$")
        cmake_path(RELATIVE_PATH header BASE_DIRECTORY "${V5_CHECK_PREFIX}/include" OUTPUT_VARIABLE relative)
        set(source "${CMAKE_CURRENT_BINARY_DIR}/headers/${relative}.cpp")
        file(WRITE "${source}" "#include \"${relative}\"\n")
        list(APPEND sources "${source}")
    endif()
endforeach()
# The headers compile with the oldest standard the library says it needs, as a team's program might
add_library(check OBJECT ${sources})
get_target_property(standard ${LIBRARY} V5_CXX_STANDARD)
set_target_properties(check PROPERTIES CXX_STANDARD ${standard} CXX_STANDARD_REQUIRED ON)
target_link_libraries(check PRIVATE ${LIBRARY}::${LIBRARY})
# The library itself, from its installed sources. Not through check, which doesn't wait for it to build.
get_target_property(type ${LIBRARY} TYPE)
if(NOT type STREQUAL "INTERFACE_LIBRARY")
    add_custom_target(check-library ALL)
    add_dependencies(check-library ${LIBRARY})
endif()
]])
    foreach(target IN LISTS targets)
        message(STATUS "Checking ${library} on ${target}")
        set(build "${project}/build-${target}")
        # Not -DPREFIX: CMake can't identify the compiler with a PREFIX variable set
        set(arguments -S "${project}" -B "${build}" -G Ninja "-DCMAKE_PREFIX_PATH=${PREFIX}"
            "-DV5_CHECK_PREFIX=${PREFIX}" "-DLIBRARY=${library}")
        if(target STREQUAL "V5")
            list(APPEND arguments --toolchain "${CMAKE_CURRENT_LIST_DIR}/v5-toolchain.cmake")
        endif()
        # Fresh, so nothing cached by an earlier check, such as of another prefix, is used
        execute_process(COMMAND "${CMAKE_COMMAND}" --fresh ${arguments} RESULT_VARIABLE failed)
        if(NOT failed)
            execute_process(COMMAND "${CMAKE_COMMAND}" --build "${build}" RESULT_VARIABLE failed)
        endif()
        if(failed)
            message(FATAL_ERROR "${library} doesn't build on ${target} in a project of its own, as it would in a "
                "team's: see above.")
        endif()
    endforeach()
endforeach()
message(STATUS "Checked ${libraries}")
