cmake_minimum_required(VERSION 3.16)
project(spirv-cross-test CXX)

# Verify CMake target
find_package(spirv_cross_c CONFIG REQUIRED)

add_executable(main main.cpp)
target_link_libraries(main PRIVATE spirv-cross-c)

# Verify Pkg target
find_package(PkgConfig REQUIRED)
pkg_check_modules(spirv_cross_c REQUIRED IMPORTED_TARGET spirv-cross-c)

add_executable(main_pkg main.cpp)
target_link_libraries(main_pkg PRIVATE PkgConfig::spirv_cross_c)
