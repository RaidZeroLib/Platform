# A stand-in for a platform package such as rz-pros, so these tests don't depend on one: newlib's startup code, with no
# operating system underneath. Programs linked with it build but don't run on a V5.
find_package(v5-cmake REQUIRED)
if(NOT TARGET test::platform)
    add_library(test::platform INTERFACE IMPORTED)
    target_link_options(test::platform INTERFACE --specs=nosys.specs)
    v5_platform(test::platform)
endif()
