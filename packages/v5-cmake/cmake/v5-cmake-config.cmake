# v5-cmake: building V5 programs, and libraries that ship as source, with CMake. A project finds it with
# find_package(v5-cmake) and uses four functions:
#
#   v5_program   a program for V5, run on a platform such as pros::kernel
#   v5_library   a library, which ships its sources so each team's project compiles it
#   v5_test      a test program for the host
#   v5_platform  makes a target a platform, for a platform package such as rz-pros
#
# Paths are relative to the folder of the CMakeLists.txt that adds the target. include/ there is the include folder of
# every program, test and library. In SOURCES folders, sources are the files ending in .c, .cpp, .cc, .cxx, .c++, .s
# or .S. Files in ASSETS are read with v5::asset from <v5/assets.hpp>. The functions stop the configure, with a message
# saying why, on anything they'd otherwise build wrong, such as a misspelled path or target.
#
# The helpers, named _v5_*, take caller first: the call they work for, such as v5_library(mylib), to name in their
# messages.
include_guard(GLOBAL)

# <v5/assets.hpp>, which reads assets: ASSETS links it
add_library(v5::assets INTERFACE IMPORTED GLOBAL)
target_include_directories(v5::assets INTERFACE "${CMAKE_CURRENT_LIST_DIR}/include")
target_compile_features(v5::assets INTERFACE cxx_std_20)

# _v5_require_toolchain(<caller>)
#
# Stops unless the project is configured with the V5 toolchain, which programs need. Libraries build with any
# compiler, so their tests can run on the host.
function(_v5_require_toolchain caller)
    if(NOT V5_TOOLCHAIN)
        message(FATAL_ERROR "${caller} is a program for V5, but this build doesn't use the V5 toolchain. Configure "
            "with `cmake --preset v5`, or pass --toolchain \"$ENV{CONDA_PREFIX}/share/v5-cmake/v5-toolchain.cmake\". "
            "A build folder keeps the compiler it was first configured with, so add --fresh to reconfigure one.")
    endif()
endfunction()

# _v5_defer(<function> <argument>...)
#
# Calls function with the arguments once the whole project has configured, when nothing else can change its targets.
# The call is written out with the arguments' values now: a deferred call would expand them when it runs, in another
# scope.
#
#   function  The function to call, such as _v5_library_check.
#   argument  Its arguments.
function(_v5_defer function)
    set(arguments "")
    foreach(argument IN LISTS ARGN)
        string(APPEND arguments " [[${argument}]]")
    endforeach()
    cmake_language(EVAL CODE "cmake_language(DEFER DIRECTORY [[${CMAKE_SOURCE_DIR}]] CALL ${function}${arguments})")
endfunction()

# _v5_target(<target>)
#
# Gives a program, test or library with sources the settings they all share: C23, no module scanning, and
# compile_commands.json for editors.
function(_v5_target target)
    set_target_properties(${target} PROPERTIES
        C_STANDARD 23 CXX_SCAN_FOR_MODULES OFF EXPORT_COMPILE_COMMANDS ON)
    # Lists the compiler's own include folders in compile_commands.json so editors find the standard library.
    # GCC ignores -isystem for folders it already searches, so the build is unchanged.
    foreach(language C CXX)
        foreach(directory IN LISTS CMAKE_${language}_IMPLICIT_INCLUDE_DIRECTORIES)
            target_compile_options(${target} PRIVATE "$<$<COMPILE_LANGUAGE:${language}>:SHELL:-isystem ${directory}>")
        endforeach()
    endforeach()
endfunction()

# _v5_standard(<caller> <target> <scope> <standard>)
#
# Compiles target with C++<standard>, and schedules _v5_standard_check for it.
#
#   target    The program, test or library.
#   scope     How the standard applies: PRIVATE for a program or test, which only compiles with it; PUBLIC for a
#             library, which also requires it of whatever links it; INTERFACE for a header-only library, which only
#             requires it.
#   standard  The standard, such as 23. Stops unless the compiler supports it.
function(_v5_standard caller target scope standard)
    if(NOT "cxx_std_${standard}" IN_LIST CMAKE_CXX_COMPILE_FEATURES)
        message(FATAL_ERROR "${caller} has CXX_STANDARD ${standard}, which isn't a C++ standard this compiler "
            "supports, such as 20, 23 or 26.")
    endif()
    if(NOT scope STREQUAL "INTERFACE")
        set_target_properties(${target} PROPERTIES CXX_STANDARD ${standard})
    endif()
    if(NOT scope STREQUAL "PRIVATE")
        target_compile_features(${target} ${scope} cxx_std_${standard})
    endif()
    set_target_properties(${target} PROPERTIES V5_CXX_STANDARD ${standard})
    _v5_defer(_v5_standard_check "${caller}" ${target})
endfunction()

# _v5_standard_check(<caller> <target>)
#
# Stops if target links something that needs a newer C++ standard than its own, directly or through what that links,
# where CMake would raise target's standard silently. Runs once the project has configured.
#
#   target  The program, test or library, whose standard _v5_standard recorded.
function(_v5_standard_check caller target)
    set(order 98 11 14 17 20 23 26)
    get_target_property(standard ${target} V5_CXX_STANDARD)
    list(FIND order ${standard} own)
    get_property(links TARGET ${target} PROPERTY LINK_LIBRARIES)
    get_property(interface_links TARGET ${target} PROPERTY INTERFACE_LINK_LIBRARIES)
    foreach(direct IN LISTS links interface_links)
        # Everything direct brings, each target once
        set(pending "${direct}")
        set(seen "")
        while(pending)
            list(POP_FRONT pending link)
            # A static library's private links, as $<LINK_ONLY:...>, pass on no compile requirements
            if(NOT TARGET "${link}" OR link IN_LIST seen)
                continue()
            endif()
            list(APPEND seen "${link}")
            get_property(features TARGET ${link} PROPERTY INTERFACE_COMPILE_FEATURES)
            foreach(feature IN LISTS features)
                if(feature MATCHES "^cxx_std_([0-9]+)$")
                    list(FIND order ${CMAKE_MATCH_1} needed)
                    if(needed GREATER own)
                        if(link STREQUAL direct)
                            set(through "")
                        else()
                            set(through " through ${link}")
                        endif()
                        message(FATAL_ERROR "${caller} has CXX_STANDARD ${standard}, but links ${direct}, which needs "
                            "C++${CMAKE_MATCH_1}${through}: raise it to ${CMAKE_MATCH_1}.")
                    endif()
                endif()
            endforeach()
            get_property(next TARGET ${link} PROPERTY INTERFACE_LINK_LIBRARIES)
            list(APPEND pending ${next})
        endwhile()
    endforeach()
endfunction()

# v5_platform(<target>)
#
# Makes target a platform, which programs run on: it provides their startup code and whatever else every program on it
# links, such as a kernel. Programs name theirs with PLATFORM, and so do libraries built for one. Everything a program
# links must agree on its platform, so a program can't run on two.
function(v5_platform target)
    set_target_properties(${target} PROPERTIES INTERFACE_V5_PLATFORM ${target} COMPATIBLE_INTERFACE_STRING V5_PLATFORM)
endfunction()

# _v5_require_platform(<caller> <platform> [<out>])
#
# Stops unless platform is a target that v5_platform made a platform.
#
#   platform  The target named by PLATFORM, such as pros::kernel, or an alias of one.
#   out       If given, set to the name v5_platform gave the platform, which its aliases share.
function(_v5_require_platform caller platform)
    if(NOT TARGET ${platform})
        message(FATAL_ERROR "${caller} runs on ${platform}, which isn't a target: find its package first, such as "
            "find_package(rz-pros) for pros::kernel.")
    endif()
    get_target_property(name ${platform} INTERFACE_V5_PLATFORM)
    if(NOT name)
        message(FATAL_ERROR "${caller} runs on ${platform}, which isn't a platform: pass libraries as LIBRARIES, "
            "and make platforms with v5_platform.")
    endif()
    if(ARGC GREATER 2)
        set(${ARGV2} ${name} PARENT_SCOPE)
    endif()
endfunction()

# _v5_arguments(<caller> <unparsed> <missing>)
#
# Stops if a function was given anything it doesn't take, or a keyword with nothing after it. Takes what
# cmake_parse_arguments found.
#
#   unparsed  Its <prefix>_UNPARSED_ARGUMENTS: arguments that follow no keyword, such as a bare path.
#   missing   Its <prefix>_KEYWORDS_MISSING_VALUES: keywords with nothing after them.
function(_v5_arguments caller unparsed missing)
    if(unparsed)
        message(FATAL_ERROR "${caller} was given ${unparsed}: name sources with SOURCES.")
    endif()
    foreach(keyword IN LISTS missing)
        message(FATAL_ERROR "${caller} has ${keyword} with nothing after it.")
    endforeach()
endfunction()

# _v5_path(<caller> <keyword> <path> <out>)
#
# Sets out to the absolute, normalized path of a path given to a keyword. Stops if it doesn't exist.
#
#   keyword  The keyword the path was given to, such as SOURCES, for messages.
#   path     The path, absolute or relative to the folder.
#   out      The variable to set.
function(_v5_path caller keyword path out)
    cmake_path(ABSOLUTE_PATH path BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE OUTPUT_VARIABLE absolute)
    if(NOT EXISTS "${absolute}")
        message(FATAL_ERROR "${caller} has ${keyword} ${path}, which doesn't exist.")
    endif()
    set(${out} "${absolute}" PARENT_SCOPE)
endfunction()

# _v5_sources(<caller> <out> <path>...)
#
# Sets out to the absolute paths of the sources in the given files and folders. Folders add the files with a source's
# extension, and the headers beside them, which compile with them. Stops if a path doesn't exist, or a folder holds no
# sources.
#
#   out   The variable to set.
#   path  The SOURCES files and folders.
function(_v5_sources caller out)
    set(source_extensions c cpp cc cxx c++ s S)
    set(header_extensions h hh hpp hxx h++ inc ipp)
    set(sources "")
    foreach(path IN LISTS ARGN)
        _v5_path("${caller}" SOURCES "${path}" absolute)
        if(IS_DIRECTORY "${absolute}")
            list(TRANSFORM source_extensions PREPEND "${absolute}/*." OUTPUT_VARIABLE patterns)
            file(GLOB_RECURSE found CONFIGURE_DEPENDS LIST_DIRECTORIES false ${patterns})
            if(NOT found)
                message(FATAL_ERROR "${caller} has SOURCES ${path}, which holds no sources.")
            endif()
            list(TRANSFORM header_extensions PREPEND "${absolute}/*." OUTPUT_VARIABLE patterns)
            file(GLOB_RECURSE headers CONFIGURE_DEPENDS LIST_DIRECTORIES false ${patterns})
            list(APPEND sources ${found} ${headers})
        else()
            list(APPEND sources "${absolute}")
        endif()
    endforeach()
    set(${out} ${sources} PARENT_SCOPE)
endfunction()

# _v5_require_sources(<caller> <sources>)
#
# Stops unless a program or test was given SOURCES.
#
#   sources  What SOURCES was given.
function(_v5_require_sources caller sources)
    if(NOT sources)
        message(FATAL_ERROR "${caller} needs SOURCES, the files and folders of its sources, such as src.")
    endif()
endfunction()

# _v5_link(<caller> <target> <scope> <library>...)
#
# Links the libraries to target, after checking each is a target, so a misspelled name stops the configure instead of
# reaching the linker as -l<name>.
#
#   target   The program, test or library linking them.
#   scope    PRIVATE, PUBLIC or INTERFACE, as for target_link_libraries.
#   library  The libraries, by target name.
function(_v5_link caller target scope)
    foreach(library IN LISTS ARGN)
        if(NOT TARGET ${library})
            string(REGEX REPLACE "::.*" "" package "${library}")
            message(FATAL_ERROR "${caller} links ${library}, which isn't a target: find its package first, such as "
                "find_package(${package}).")
        endif()
    endforeach()
    target_link_libraries(${target} ${scope} ${ARGN})
endfunction()

# _v5_executable(<caller> <name> <standard> <sources> <libraries>)
#
# What v5_program and v5_test share: an executable of the sources, with include/ for its headers, linking the
# libraries in order.
#
#   name       The executable.
#   standard   Its C++ standard, from CXX_STANDARD: 26 if empty.
#   sources    The SOURCES files and folders, as one list.
#   libraries  What it links, as one list, in order: a program's platform, then its libraries.
function(_v5_executable caller name standard sources libraries)
    _v5_sources("${caller}" files ${sources})
    add_executable(${name} ${files})
    target_include_directories(${name} PRIVATE include)
    _v5_link("${caller}" ${name} PRIVATE ${libraries})
    _v5_target(${name})
    if(NOT standard)
        set(standard 26)
    endif()
    _v5_standard("${caller}" ${name} PRIVATE ${standard})
endfunction()

# v5_program(<name> SOURCES <file or folder>... PLATFORM <target> [LIBRARIES <target>...]
#            [ASSETS <file or folder>...] [CXX_STANDARD <n>])
#
# A program for V5, built as <name>.elf, and <name>.bin for uploading. Needs the V5 toolchain.
#
#   SOURCES       Its sources: files, and folders of them, such as src. Its headers are in include/.
#   PLATFORM      The platform it runs on, such as pros::kernel from rz-pros.
#   LIBRARIES     The libraries it links, by target name, such as RaidZeroLib-pros or Au::au.
#   ASSETS        Files to build into it, and folders of them, read with v5::asset<"file">(). A file is named by its
#                 path in its folder, or by its own name when listed itself.
#   CXX_STANDARD  The C++ standard it compiles with: 26 unless given. Each library it links may need a newer one.
function(v5_program name)
    set(caller "v5_program(${name})")
    _v5_require_toolchain("${caller}")
    cmake_parse_arguments(PARSE_ARGV 1 arg "" "PLATFORM;CXX_STANDARD" "SOURCES;ASSETS;LIBRARIES")
    _v5_arguments("${caller}" "${arg_UNPARSED_ARGUMENTS}" "${arg_KEYWORDS_MISSING_VALUES}")
    _v5_require_sources("${caller}" "${arg_SOURCES}")
    if(NOT arg_PLATFORM)
        message(FATAL_ERROR "${caller} needs PLATFORM, the platform it runs on, such as pros::kernel from rz-pros.")
    endif()
    _v5_require_platform("${caller}" ${arg_PLATFORM})
    # The platform links first, then the libraries
    set(libraries ${arg_PLATFORM} ${arg_LIBRARIES})
    _v5_executable("${caller}" ${name} "${arg_CXX_STANDARD}" "${arg_SOURCES}" "${libraries}")
    set_target_properties(${name} PROPERTIES SUFFIX .elf)
    if(arg_ASSETS)
        _v5_assets("${caller}" ${name} ${arg_ASSETS})
    endif()
    add_custom_command(TARGET ${name} POST_BUILD
        COMMAND ${CMAKE_OBJCOPY} -O binary -R .hot_init $<TARGET_FILE:${name}> ${name}.bin
        BYPRODUCTS ${name}.bin)
endfunction()

# v5_test(<name> SOURCES <file or folder>... [LIBRARIES <target>...] [CXX_STANDARD <n>])
#
# A test program, built with the host's compiler as build/<name>, which runs it directly. It runs where it's built, so
# it doesn't build with the V5 toolchain.
#
#   SOURCES       Its sources: files, and folders of them, such as test. Its headers are in include/.
#   LIBRARIES     What it links: the library it tests, and a test framework such as GTest::gtest_main.
#   CXX_STANDARD  The C++ standard it compiles with: 26 unless given.
function(v5_test name)
    set(caller "v5_test(${name})")
    if(V5_TOOLCHAIN)
        message(FATAL_ERROR "${caller} is a test that runs on this computer, but this build uses the V5 toolchain. "
            "Configure without it, such as with `cmake --preset test`, in a build folder of its own.")
    endif()
    cmake_parse_arguments(PARSE_ARGV 1 arg "" "CXX_STANDARD" "SOURCES;LIBRARIES")
    _v5_arguments("${caller}" "${arg_UNPARSED_ARGUMENTS}" "${arg_KEYWORDS_MISSING_VALUES}")
    _v5_require_sources("${caller}" "${arg_SOURCES}")
    _v5_executable("${caller}" ${name} "${arg_CXX_STANDARD}" "${arg_SOURCES}" "${arg_LIBRARIES}")
endfunction()

# _v5_assets(<caller> <target> <path>...)
#
# Builds the files and folders into target, for v5::asset to read: v5::asset<"file">() for a program's,
# v5::asset<"library", "file">() for a library's. It generates <target>-assets.cpp, which embeds each file with the
# assembler's .incbin and defines its v5::asset. That works with any GCC or Clang that targets ELF, the host's
# included. The symbols are local to that file, so no two targets' can clash, and aligned to 16 bytes, so data can be
# read as wider types. Stops if a path doesn't exist, two files have the same name, or a library's file is outside the
# project, since it can't ship.
#
#   target  The program or library. A library's assets ship with it, unless this is a team's project compiling it.
#   path    The ASSETS files and folders. A file is named by its path in its folder, or by its own name when listed.
function(_v5_assets caller target)
    # A program's assets are its own. A library's are read with its name, and ship with it in the author's project.
    get_target_property(type ${target} TYPE)
    if(type STREQUAL "EXECUTABLE")
        set(owner "")
        set(scope PRIVATE)
        set(ship FALSE)
    else()
        set(owner "\"${target}\", ")
        set(scope PUBLIC)
        # Set by an installed library's config, which runs its file again in a team's project, where nothing ships
        if(DEFINED V5_LIBRARY_INCLUDE)
            set(ship FALSE)
        else()
            set(ship TRUE)
        endif()
    endif()
    set(code "#include <v5/assets.hpp>\n")
    # Each asset's name, its path in the project for messages, and its absolute path
    set(names "")
    set(sources "")
    set(assets "")
    foreach(path IN LISTS ARGN)
        _v5_path("${caller}" ASSETS "${path}" absolute)
        if(IS_DIRECTORY "${absolute}")
            set(folder "${absolute}")
            file(GLOB_RECURSE files CONFIGURE_DEPENDS RELATIVE "${absolute}" "${absolute}/*")
        else()
            cmake_path(GET absolute PARENT_PATH folder)
            cmake_path(GET absolute FILENAME files)
        endif()
        # Each file: checked, shipped, and given its definition
        foreach(file IN LISTS files)
            set(asset "${folder}/${file}")
            cmake_path(RELATIVE_PATH asset BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" OUTPUT_VARIABLE source)
            if(ship AND source MATCHES "^\\.\\./")
                message(FATAL_ERROR "${caller} has ASSETS ${path}, which is outside the project, so it can't ship.")
            endif()
            list(FIND names "${file}" index)
            if(NOT index EQUAL -1)
                list(GET sources ${index} other)
                message(FATAL_ERROR "${caller} has the assets ${other} and ${source}, both named ${file}: rename one "
                    "of them.")
            endif()
            list(LENGTH names index)
            list(APPEND names "${file}")
            list(APPEND sources "${source}")
            list(APPEND assets "${asset}")
            if(ship)
                _v5_ship(${target} "${asset}")
                cmake_path(GET source PARENT_PATH directory)
                install(FILES "${asset}" DESTINATION "share/${target}/${directory}" COMPONENT ${target})
            endif()
            # Its bytes between two labels, and v5::asset returning them. The name is escaped for a C++ string.
            set(symbol "v5_asset_${index}")
            string(REPLACE "\\" "\\\\" quoted "${file}")
            string(REPLACE "\"" "\\\"" quoted "${quoted}")
            string(CONFIGURE [=[

// @source@
__asm__(R"(
    .pushsection .rodata.@symbol@, "a"
    .balign 16
@symbol@_start:
    .incbin "@asset@"
@symbol@_end:
    .popsection
)");
extern const std::byte @symbol@_start[] __asm__("@symbol@_start");
extern const std::byte @symbol@_end[] __asm__("@symbol@_end");
template <> std::span<const std::byte> v5::asset<@owner@"@quoted@">() { return {@symbol@_start, @symbol@_end}; }
]=] definition @ONLY)
            string(APPEND code "${definition}")
        endforeach()
    endforeach()
    # Written only when it changes, and rebuilt when an asset does. Never link-time optimized, which could compile its
    # assembly apart from the functions that read the symbols, and gains nothing for these few small functions.
    set(generated "${CMAKE_CURRENT_BINARY_DIR}/${target}-assets.cpp")
    file(CONFIGURE OUTPUT "${generated}" CONTENT "@code@" @ONLY)
    set_source_files_properties("${generated}" PROPERTIES OBJECT_DEPENDS "${assets}" COMPILE_OPTIONS -fno-lto)
    target_sources(${target} PRIVATE "${generated}")
    target_link_libraries(${target} ${scope} v5::assets)
endfunction()

# _v5_ship(<name> <file>)
#
# Records that a library ships file. Stops if another library in the project already ships it, since installing both
# would overwrite one with the other.
#
#   name  The library.
#   file  The file's absolute path.
function(_v5_ship name file)
    get_property(owner GLOBAL PROPERTY "v5_shipped ${file}")
    if(owner AND NOT owner STREQUAL name)
        message(FATAL_ERROR "${name} ships ${file}, which ${owner} ships too: leave it out of one of them.")
    endif()
    set_property(GLOBAL PROPERTY "v5_shipped ${file}" ${name})
endfunction()

# v5_library(<name> [SOURCES <file or folder>...] HEADERS <file or folder>... CXX_STANDARD <n>
#            [PLATFORM <target>] [LIBRARIES <target>...] [ASSETS <file or folder>...])
#
# A library that ships as source: installing it ships its sources, headers, assets and the file that calls
# v5_library, and a team's find_package(<name>) runs that file again to compile it in the team's project. Call it from
# a file of its own, such as cmake/<name>.cmake, which finds the library's dependencies first. A project's libraries
# find each other with find_package too, as teams will. Anything that would work for the author but not in a team's
# project stops the author's configure instead.
#
#   SOURCES       Its sources: files, and folders of them, such as src/<name>. Headers in those folders ship with the
#                 sources. Without SOURCES, it's header-only.
#   HEADERS       The headers it ships, in include/: files, and folders of them, such as include/<name>. Only these
#                 ship, so list every header programs include.
#   CXX_STANDARD  The oldest C++ standard its code needs. It compiles with it, and programs linking it need at least it.
#   PLATFORM      The platform it's built for, if it uses one, such as pros::kernel from rz-pros. Programs linking it
#                 then run on it. Without PLATFORM, it builds for any platform, and with the host's compiler for tests.
#   LIBRARIES     The libraries it uses, by target name. Programs linking it get them too.
#   ASSETS        Files to build into it, and folders of them, read with v5::asset<"<name>", "file">(). Needs SOURCES.
function(v5_library name)
    set(caller "v5_library(${name})")
    # Its file ships, so it holds this library alone
    if(CMAKE_CURRENT_LIST_FILE STREQUAL "${CMAKE_CURRENT_SOURCE_DIR}/CMakeLists.txt")
        message(FATAL_ERROR "${caller} ships the file that calls it, so call it from its own file, such as "
            "library.cmake, and include that from CMakeLists.txt.")
    endif()
    get_property(previous GLOBAL PROPERTY "v5_library ${CMAKE_CURRENT_LIST_FILE}")
    if(previous)
        message(FATAL_ERROR "${caller} is in the same file as v5_library(${previous}), but each library ships its own "
            "file: give ${name} its own file, such as ${name}.cmake.")
    endif()
    set_property(GLOBAL PROPERTY "v5_library ${CMAKE_CURRENT_LIST_FILE}" ${name})
    cmake_parse_arguments(PARSE_ARGV 1 arg "" "PLATFORM;CXX_STANDARD" "SOURCES;HEADERS;ASSETS;LIBRARIES")
    _v5_arguments("${caller}" "${arg_UNPARSED_ARGUMENTS}" "${arg_KEYWORDS_MISSING_VALUES}")
    if(NOT arg_HEADERS)
        message(FATAL_ERROR "${caller} needs HEADERS, the files and folders of include/ it ships, such as "
            "include/${name}.")
    endif()
    if(NOT arg_CXX_STANDARD)
        message(FATAL_ERROR "${caller} needs CXX_STANDARD, the oldest C++ standard its code needs, such as 20.")
    endif()
    # The same file builds it in two places: the author's project, which ships it, and a team's, which compiles it from
    # what shipped. The installed package's config sets V5_LIBRARY_INCLUDE before running it.
    if(DEFINED V5_LIBRARY_INCLUDE)
        set(installed TRUE)
    else()
        set(installed FALSE)
    endif()
    if(arg_ASSETS AND NOT arg_SOURCES)
        message(FATAL_ERROR "${caller} has ASSETS but no SOURCES: a header-only library has nothing to link them "
            "into.")
    endif()
    # The target, with its standard, platform, libraries and assets
    if(NOT arg_SOURCES)
        add_library(${name} INTERFACE)
        set(scope INTERFACE)
    else()
        _v5_sources("${caller}" sources ${arg_SOURCES})
        add_library(${name} STATIC ${sources})
        # The include folders of the project's own folder don't reach it in a team's project, so they don't here either,
        # and it compiles the same in both
        set_target_properties(${name} PROPERTIES INCLUDE_DIRECTORIES "")
        set(scope PUBLIC)
        _v5_target(${name})
    endif()
    add_library(${name}::${name} ALIAS ${name})
    _v5_standard("${caller}" ${name} ${scope} ${arg_CXX_STANDARD})
    set(platform "")
    if(arg_PLATFORM)
        _v5_require_platform("${caller}" ${arg_PLATFORM} platform)
        target_link_libraries(${name} ${scope} ${arg_PLATFORM})
    endif()
    _v5_link("${caller}" ${name} ${scope} ${arg_LIBRARIES})
    set_target_properties(${name} PROPERTIES
        V5_LIBRARY_FILE "${CMAKE_CURRENT_LIST_FILE}" V5_LIBRARY_PLATFORM "${platform}")
    if(arg_ASSETS)
        _v5_assets("${caller}" ${name} ${arg_ASSETS})
    endif()

    # The headers it ships, in the project or, in a team's project, in the prefix. Each must be in include/.
    if(installed)
        cmake_path(GET V5_LIBRARY_INCLUDE PARENT_PATH root)
    else()
        set(root "${CMAKE_CURRENT_SOURCE_DIR}")
    endif()
    set(headers "")
    foreach(path IN LISTS arg_HEADERS)
        cmake_path(ABSOLUTE_PATH path BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" NORMALIZE OUTPUT_VARIABLE absolute)
        cmake_path(RELATIVE_PATH absolute BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" OUTPUT_VARIABLE relative)
        if(NOT relative MATCHES "^include(/|$)")
            message(FATAL_ERROR "${caller} has HEADERS ${path}, which isn't in include/: a team's project includes "
                "them from there.")
        endif()
        if(IS_DIRECTORY "${root}/${relative}")
            file(GLOB_RECURSE found CONFIGURE_DEPENDS RELATIVE "${root}" "${root}/${relative}/*")
            list(APPEND headers ${found})
        elseif(EXISTS "${root}/${relative}")
            list(APPEND headers "${relative}")
        else()
            message(FATAL_ERROR "${caller} has HEADERS ${path}, which doesn't exist.")
        endif()
    endforeach()
    list(TRANSFORM headers PREPEND "${root}/" OUTPUT_VARIABLE paths)
    # For check-library.cmake, which compiles each of them on its own
    set_target_properties(${name} PROPERTIES V5_LIBRARY_HEADERS "${paths}")

    # In a team's project, that's all: the rest ships it, in the author's
    if(installed)
        target_include_directories(${name} ${scope} "${V5_LIBRARY_INCLUDE}")
        return()
    endif()
    target_include_directories(${name} ${scope} include)

    # Its sources and file go to share/<name>/, keeping their paths in the project, and its headers to include/. No two
    # libraries can ship the same file, since installing both would overwrite one with the other.
    set(shipped "")
    foreach(file IN LISTS sources CMAKE_CURRENT_LIST_FILE)
        cmake_path(ABSOLUTE_PATH file BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}")
        cmake_path(RELATIVE_PATH file BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" OUTPUT_VARIABLE relative)
        if(relative MATCHES "^\\.\\./")
            message(FATAL_ERROR "${caller} ships ${file}, which is outside the project.")
        endif()
        cmake_path(GET relative PARENT_PATH directory)
        install(FILES "${file}" DESTINATION "share/${name}/${directory}" COMPONENT ${name})
        _v5_ship(${name} "${file}")
        list(APPEND shipped "${file}")
    endforeach()
    set_target_properties(${name} PROPERTIES V5_LIBRARY_SHIPPED "${shipped}")
    foreach(header IN LISTS headers)
        cmake_path(GET header PARENT_PATH directory)
        install(FILES "${root}/${header}" DESTINATION "${directory}" COMPONENT ${name})
        _v5_ship(${name} "${root}/${header}")
    endforeach()

    # The package's two files: share/<name>/CMakeLists.txt, which runs its file, and the config find_package runs
    set(package "${CMAKE_CURRENT_BINARY_DIR}/${name}-package")
    cmake_path(RELATIVE_PATH CMAKE_CURRENT_LIST_FILE BASE_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}" OUTPUT_VARIABLE file)
    # A folder inherits the settings of the folder that adds it, so a team's add_compile_options, definitions, include
    # folders and flags would reach the library's sources: it compiles with only its author's settings. The cached flags
    # stay, with the toolchain's and any the whole build was configured with.
    file(CONFIGURE OUTPUT "${package}/CMakeLists.txt" CONTENT [=[
set_directory_properties(PROPERTIES COMPILE_OPTIONS "" COMPILE_DEFINITIONS "" INCLUDE_DIRECTORIES "" LINK_OPTIONS "")
set(CMAKE_C_FLAGS "$CACHE{CMAKE_C_FLAGS}")
set(CMAKE_CXX_FLAGS "$CACHE{CMAKE_CXX_FLAGS}")
include(@file@)
]=] @ONLY)
    install(FILES "${package}/CMakeLists.txt" DESTINATION "share/${name}" COMPONENT ${name})
    file(CONFIGURE OUTPUT "${package}/${name}Config.cmake" CONTENT [=[
# Compiles @name@ from its installed sources, once per project, unless a target of the project has its name.
block()
    if(TARGET @name@)
        get_target_property(file @name@ V5_LIBRARY_FILE)
        if(NOT file)
            message(FATAL_ERROR "find_package(@name@) found the library @name@, but this project already has a "
                "target named @name@: rename that target.")
        endif()
    else()
        cmake_path(SET V5_LIBRARY_INCLUDE NORMALIZE "${CMAKE_CURRENT_LIST_DIR}/../../../include")
        cmake_path(SET folder NORMALIZE "${CMAKE_CURRENT_LIST_DIR}/../../@name@")
        add_subdirectory("${folder}" "${CMAKE_BINARY_DIR}/v5-libraries/@name@" EXCLUDE_FROM_ALL SYSTEM)
    endif()
endblock()
]=] @ONLY)
    install(FILES "${package}/${name}Config.cmake" DESTINATION "share/cmake/${name}" COMPONENT ${name})
    # Lets find_package(${name}) in this project's other libraries find this one, as it finds the installed package
    file(WRITE "${CMAKE_FIND_PACKAGE_REDIRECTS_DIR}/${name}Config.cmake" "")
    # Checks the library once the whole project has configured, after anything else has changed it
    _v5_defer(_v5_library_check ${name})
endfunction()

# _v5_library_check(<name>)
#
# Stops if a library, once the whole project has configured, has something a team's project wouldn't give it: a source
# that doesn't ship, definitions from add_compile_definitions, an include folder other than include/, or a link to a
# target the project defines. Also stops if it links a platform other than with PLATFORM.
#
#   name  The library, from v5_library.
function(_v5_library_check name)
    get_target_property(file ${name} V5_LIBRARY_FILE)
    get_target_property(directory ${name} SOURCE_DIR)
    get_target_property(shipped ${name} V5_LIBRARY_SHIPPED)
    get_property(sources TARGET ${name} PROPERTY SOURCES)
    foreach(source IN LISTS sources)
        cmake_path(ABSOLUTE_PATH source BASE_DIRECTORY "${directory}")
        cmake_path(IS_PREFIX CMAKE_BINARY_DIR "${source}" generated)
        if(NOT source MATCHES "\\$<" AND NOT generated AND NOT source IN_LIST shipped)
            message(FATAL_ERROR "${name} has the source ${source}, which doesn't ship with it: pass it to "
                "v5_library(${name}) in ${file}.")
        endif()
    endforeach()
    # CMake applies a folder's definitions when compiling, rather than copying them to targets, so they can't be cleared
    get_directory_property(definitions DIRECTORY "${directory}" COMPILE_DEFINITIONS)
    get_target_property(type ${name} TYPE)
    if(definitions AND NOT type STREQUAL "INTERFACE_LIBRARY")
        message(FATAL_ERROR "${name} gets ${definitions} from add_compile_definitions, which a team's project won't "
            "give it: define them on the targets that need them, with target_compile_definitions.")
    endif()
    get_property(includes TARGET ${name} PROPERTY INCLUDE_DIRECTORIES)
    get_property(interface_includes TARGET ${name} PROPERTY INTERFACE_INCLUDE_DIRECTORIES)
    foreach(include IN LISTS includes interface_includes)
        cmake_path(IS_PREFIX directory "${include}" NORMALIZE inside)
        if(inside AND NOT include STREQUAL "${directory}/include")
            message(FATAL_ERROR "${name} has the include folder ${include}, which doesn't ship with it: only include/ "
                "does.")
        endif()
    endforeach()
    get_property(links TARGET ${name} PROPERTY LINK_LIBRARIES)
    get_property(interface_links TARGET ${name} PROPERTY INTERFACE_LINK_LIBRARIES)
    get_target_property(own ${name} V5_LIBRARY_PLATFORM)
    foreach(link IN LISTS links interface_links)
        if(TARGET "${link}")
            # Platforms are linked only with PLATFORM, which passes them on to programs, so they agree on one
            get_target_property(platform ${link} INTERFACE_V5_PLATFORM)
            if(platform AND NOT platform STREQUAL own)
                if(own)
                    message(FATAL_ERROR "${name} links ${link}, but it's built for ${own}: a library has one platform.")
                endif()
                message(FATAL_ERROR "${name} links ${link}: pass it as v5_library(${name} PLATFORM ${link}).")
            endif()
            get_target_property(aliased ${link} ALIASED_TARGET)
            if(aliased)
                set(link ${aliased})
            endif()
            get_target_property(imported ${link} IMPORTED)
            get_target_property(library_file ${link} V5_LIBRARY_FILE)
            if(NOT imported AND NOT library_file)
                message(FATAL_ERROR "${name} links ${link}, which a team's project won't have: link packages from "
                    "find_package, or libraries from v5_library.")
            endif()
        endif()
    endforeach()
endfunction()
