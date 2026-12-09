include_guard(GLOBAL)

set(RZ_PROS_KERNEL_VERSION @KERNEL_VERSION@)
set(RZ_PROS_LVGL_VERSION @LVGL_VERSION@)

if(DEFINED ENV{XDG_CACHE_HOME})
    set(_cache "$ENV{XDG_CACHE_HOME}/rz")
elseif(CMAKE_HOST_WIN32)
    set(_cache "$ENV{LOCALAPPDATA}/rz")
else()
    set(_cache "$ENV{HOME}/.cache/rz")
endif()

# PROS templates contain VEX's SDK or have no license, so they are downloaded instead of packaged.
# Files are made read-only because editors open them when navigating into PROS headers.
function(_rz_pros_fetch name url sha256 out_dir)
    set(dir "${_cache}/pros/${name}")
    file(LOCK "${dir}.lock")
    if(NOT EXISTS "${dir}")
        message(STATUS "Downloading PROS ${name}")
        file(DOWNLOAD "${url}" "${dir}.zip" EXPECTED_HASH SHA256=${sha256})
        file(ARCHIVE_EXTRACT INPUT "${dir}.zip" DESTINATION "${dir}.tmp")
        file(CHMOD_RECURSE "${dir}.tmp"
            FILE_PERMISSIONS OWNER_READ GROUP_READ WORLD_READ
            DIRECTORY_PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)
        file(RENAME "${dir}.tmp" "${dir}")
        file(REMOVE "${dir}.zip")
    endif()
    file(LOCK "${dir}.lock" RELEASE)
    set(${out_dir} "${dir}" PARENT_SCOPE)
endfunction()

_rz_pros_fetch(kernel@${RZ_PROS_KERNEL_VERSION}
    "https://github.com/purduesigbots/pros/releases/download/${RZ_PROS_KERNEL_VERSION}/kernel%40${RZ_PROS_KERNEL_VERSION}.zip"
    @KERNEL_SHA256@ RZ_PROS_KERNEL_DIR)
_rz_pros_fetch(liblvgl@${RZ_PROS_LVGL_VERSION}
    "https://pros.cs.purdue.edu/v5/_static/releases/liblvgl%40${RZ_PROS_LVGL_VERSION}.zip"
    @LVGL_SHA256@ RZ_PROS_LVGL_DIR)

set(_firmware "${RZ_PROS_KERNEL_DIR}/firmware")
add_library(pros::kernel INTERFACE IMPORTED)
target_include_directories(pros::kernel INTERFACE "${RZ_PROS_KERNEL_DIR}/include" "${RZ_PROS_LVGL_DIR}/include")
target_compile_definitions(pros::kernel INTERFACE
    _POSIX_THREADS _UNIX98_THREAD_MUTEX_ATTRIBUTES _POSIX_TIMERS _POSIX_MONOTONIC_CLOCK
    _PROS_INCLUDE_LIBLVGL_LLEMU_H _PROS_INCLUDE_LIBLVGL_LLEMU_HPP)
target_compile_options(pros::kernel INTERFACE
    -ffunction-sections -fdata-sections -funwind-tables $<$<COMPILE_LANGUAGE:C,CXX>:-Wno-psabi>)
# PROS links its own libc and libm, so only libgcc and libstdc++ come from the toolchain. The order
# of the libraries matches PROS's and decides which of several weak definitions is used.
target_link_options(pros::kernel INTERFACE
    -nostdlib -funwind-tables
    "LINKER:-T,${_firmware}/v5.ld,-T,${_firmware}/v5-common.ld"
    "LINKER:--gc-sections,--no-warn-rwx-segments,--sort-section=alignment,--sort-common")
target_link_libraries(pros::kernel INTERFACE
    -Wl,--start-group
    ${_firmware}/libc.a ${RZ_PROS_LVGL_DIR}/firmware/liblvgl.a ${_firmware}/libm.a ${_firmware}/libpros.a
    -lgcc -lstdc++
    -Wl,--end-group)

# A robot program from src/ and include/, built as <project>.elf and <project>.bin.
function(v5_project)
    file(GLOB_RECURSE sources CONFIGURE_DEPENDS
        src/*.c src/*.cpp src/*.cc src/*.c++ src/*.s src/*.S)
    set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
    add_executable(${PROJECT_NAME} ${sources})
    set_target_properties(${PROJECT_NAME} PROPERTIES
        SUFFIX .elf C_STANDARD 23 CXX_STANDARD 26 CXX_SCAN_FOR_MODULES OFF)
    target_include_directories(${PROJECT_NAME} PRIVATE include)
    target_link_libraries(${PROJECT_NAME} PRIVATE pros::kernel)
    add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
        COMMAND ${CMAKE_OBJCOPY} -O binary -R .hot_init $<TARGET_FILE:${PROJECT_NAME}> ${PROJECT_NAME}.bin
        BYPRODUCTS ${PROJECT_NAME}.bin)
endfunction()
