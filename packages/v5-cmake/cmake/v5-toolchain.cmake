# v5_program and v5_test tell from this that they build for V5
set(V5_TOOLCHAIN TRUE)

set(CMAKE_SYSTEM_NAME Generic)
set(CMAKE_SYSTEM_PROCESSOR arm)

set(CMAKE_C_COMPILER arm-none-eabi-gcc)
set(CMAKE_CXX_COMPILER arm-none-eabi-g++)
set(CMAKE_ASM_COMPILER arm-none-eabi-gcc)

set(V5_FLAGS "-mcpu=cortex-a9 -mfpu=neon-fp16 -mfloat-abi=hard -mthumb -Os -g")
set(CMAKE_C_FLAGS_INIT "${V5_FLAGS}")
set(CMAKE_CXX_FLAGS_INIT "${V5_FLAGS}")
set(CMAKE_ASM_FLAGS_INIT "${V5_FLAGS}")

# CMake checks the compilers by linking a test program, which needs a platform's startup code and linker scripts
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
